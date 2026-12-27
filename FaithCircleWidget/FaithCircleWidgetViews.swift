import SwiftUI
import WidgetKit
import AppIntents

// MARK: - 1. Circle Widget Timeline Entry & Provider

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
        s.circleName = "Close Friends"
        s.inviteCode = "FAJR06"
        s.maxMembers = CircleConfig.maxCircleMembers
        s.liveReadersCount = 1
        s.awakeFajrCount = 2
        s.khatamTitle = "30 Juz"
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
            customText: "Pray for my parents' health and peace at home this week.",
            categoryRaw: "parents_family",
            categoryTitle: "Pray for my parents' health and peace at home this week.",
            aamiinCount: 3,
            hasSaidAamiin: false
        )
        return s
    }
}

// MARK: - 2. Authentic Tactile Editorial Circle Widget View (Zero Inner Boxes, Real Archival Paper & Mineral Grain!)

struct FaithCircleWidgetEntryView: View {
    let entry: FaithCircleWidgetEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.widgetRenderingMode) private var renderingMode

    private var isDarkResolved: Bool {
        #if FAITH_CIRCLE_STANDALONE_WIDGET_EXTENSION
        switch entry.snapshot.appearanceRaw {
        case "dark": return true
        case "light": return false
        default: return systemScheme == .dark
        }
        #else
        return WidgetSurfacePalette.resolveIsDark(
            systemScheme: systemScheme,
            appearanceRaw: entry.snapshot.appearanceRaw
        )
        #endif
    }

    private var lang: AppLanguage {
        AppLanguage(rawValue: entry.snapshot.languageRaw) ?? .systemPreferred
    }

    private var isGlass: Bool {
        renderingMode != .fullColor
    }

    var body: some View {
        #if FAITH_CIRCLE_STANDALONE_WIDGET_EXTENSION
        let primaryInk: Color = isGlass ? .primary : (isDarkResolved ? .white : .black)
        let secondaryInk: Color = isGlass ? .secondary : (isDarkResolved ? .white.opacity(0.65) : .black.opacity(0.6))
        let accentInk: Color = isGlass ? .primary : Color.blue
        let hairline: Color = isDarkResolved ? .white.opacity(0.14) : .black.opacity(0.10)
        #else
        let p = WidgetSurfacePalette(isDark: isDarkResolved, themeRaw: entry.snapshot.themeRaw)
        let primaryInk: Color = isGlass ? .primary : p.primaryInk
        let secondaryInk: Color = isGlass ? .secondary : p.secondaryInk
        let accentInk: Color = isGlass ? .primary : p.accent
        let hairline: Color = isGlass ? Color.primary.opacity(0.16) : (isDarkResolved ? Color.white.opacity(0.14) : Color.black.opacity(0.09))
        #endif

        Group {
            switch family {
            case .systemSmall:
                smallContent(
                    primaryInk: primaryInk,
                    secondaryInk: secondaryInk,
                    accentInk: accentInk,
                    hairline: hairline
                )
            default:
                mediumContent(
                    primaryInk: primaryInk,
                    secondaryInk: secondaryInk,
                    accentInk: accentInk,
                    hairline: hairline
                )
            }
        }
        .containerBackground(for: .widget) {
            #if FAITH_CIRCLE_STANDALONE_WIDGET_EXTENSION
            Color(isDarkResolved ? .black : .white)
            #else
            WidgetTactilePaperBackdrop(isDark: isDarkResolved)
            #endif
        }
    }

    // MARK: - .systemSmall: Pure Editorial Typography + Minimalist Ring Row

    @ViewBuilder
    private func smallContent(
        primaryInk: Color,
        secondaryInk: Color,
        accentInk: Color,
        hairline: Color
    ) -> some View {
        let snap = entry.snapshot
        let deepLink: URL = {
            if let ayah = snap.sharedAyah {
                return URL(string: "\(CircleConfig.urlScheme)://ayah/\(ayah.surahNumber)/\(ayah.ayahNumber)")
                    ?? URL(string: "\(CircleConfig.urlScheme)://open")!
            }
            return URL(string: "\(CircleConfig.urlScheme)://open")!
        }()

        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 5) {
                if snap.liveReadersCount > 0 {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 6, height: 6)
                }

                Text(snap.circleName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(accentInk)
                    .lineLimit(1)
                    .widgetAccentable()

                Spacer(minLength: 2)

                HStack(spacing: 3.5) {
                    ForEach(snap.members.prefix(4)) { m in
                        compactRing(
                            member: m,
                            size: 15,
                            lineWidth: 1.7,
                            primaryInk: primaryInk,
                            accentInk: accentInk,
                            hairline: hairline,
                            showInitial: false
                        )
                    }
                }
            }

            Spacer(minLength: 2)

            if let ayah = snap.sharedAyah {
                Text(ayah.arabicSnippet)
                    .font(.custom("AmiriQuran-Regular", size: 16))
                    .foregroundStyle(primaryInk)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .trailing)

                Text(ayah.translationSnippet)
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(secondaryInk)
                    .lineSpacing(1.4)
                    .lineLimit(2)

                Spacer(minLength: 0)

                Text("\(ayah.surahNumber):\(ayah.ayahNumber) · \(ayah.senderName)")
                    .font(.system(size: 10, weight: .medium).monospacedDigit())
                    .foregroundStyle(secondaryInk.opacity(0.75))
                    .lineLimit(1)
            } else if let prayer = snap.featuredPrayer {
                Text(prayer.customText ?? prayer.categoryTitle)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(primaryInk)
                    .lineSpacing(2)
                    .lineLimit(3)

                Spacer(minLength: 0)

                Button(intent: SayAamiinIntent()) {
                    HStack(spacing: 4) {
                        if prayer.hasSaidAamiin {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9, weight: .bold))
                        }
                        Text("Aamiin · \(prayer.aamiinCount)")
                            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                    }
                    .foregroundStyle(prayer.hasSaidAamiin ? accentInk : primaryInk)
                    .padding(.horizontal, 10)
                    .frame(height: 24)
                    .background(hairline, in: Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
            } else {
                let avg = snap.members.isEmpty
                    ? 0
                    : Int(((snap.members.reduce(0.0) { $0 + $1.completionRatio } / Double(snap.members.count)) * 100.0).rounded())

                Text("\(avg)%")
                    .font(.system(size: 30, weight: .bold).monospacedDigit())
                    .tracking(-0.8)
                    .foregroundStyle(primaryInk)

                Text(
                    AppLanguage.m(
                        lang,
                        en: "\(snap.members.count) members today",
                        id: "\(snap.members.count) anggota hari ini",
                        nl: "\(snap.members.count) leden vandaag",
                        fr: "\(snap.members.count) membres aujourd’hui",
                        de: "\(snap.members.count) Mitglieder heute",
                        zh: "今日 \(snap.members.count) 位成员",
                        ja: "今日 \(snap.members.count)人のメンバー"
                    )
                )
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(secondaryInk)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetURL(deepLink)
    }

    // MARK: - .systemMedium: Editorial Archival Canvas + Member Rings + Interactive Aamiin & Spark

    @ViewBuilder
    private func mediumContent(
        primaryInk: Color,
        secondaryInk: Color,
        accentInk: Color,
        hairline: Color
    ) -> some View {
        let snap = entry.snapshot
        let justNudged = (Date().timeIntervalSince1970 - snap.lastWidgetNudgeFeedbackAt) < 45

        VStack(alignment: .leading, spacing: 6) {
            // Top Clean Header: Circle Name + Khatam % + Crisp Member Rings
            HStack(alignment: .center, spacing: 6) {
                if snap.liveReadersCount > 0 {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 6.5, height: 6.5)
                }

                Text(snap.circleName)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(accentInk)
                    .lineLimit(1)
                    .widgetAccentable()

                if snap.khatamTitle != nil {
                    Text("· \(Int((snap.khatamProgress * 100).rounded()))%")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .foregroundStyle(secondaryInk)
                }

                Spacer(minLength: 4)

                HStack(spacing: 5) {
                    ForEach(snap.members.prefix(6)) { m in
                        compactRing(
                            member: m,
                            size: 20,
                            lineWidth: 2.0,
                            primaryInk: primaryInk,
                            accentInk: accentInk,
                            hairline: hairline,
                            showInitial: true
                        )
                    }
                }
            }

            Spacer(minLength: 0)

            // Centerpiece Content directly on Archival Paper / Mineral Surface (Zero Nested Box!)
            if let ayah = snap.sharedAyah {
                let ayahURL = URL(string: "\(CircleConfig.urlScheme)://ayah/\(ayah.surahNumber)/\(ayah.ayahNumber)")
                    ?? URL(string: "\(CircleConfig.urlScheme)://open")!

                Link(destination: ayahURL) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(ayah.arabicSnippet)
                            .font(.custom("AmiriQuran-Regular", size: 17.5))
                            .foregroundStyle(primaryInk)
                            .multilineTextAlignment(.trailing)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .trailing)

                        Text(ayah.translationSnippet)
                            .font(.system(size: 11.5, weight: .regular))
                            .foregroundStyle(secondaryInk)
                            .lineSpacing(1.6)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                }
            } else if let prayer = snap.featuredPrayer {
                VStack(alignment: .leading, spacing: 3) {
                    Text(prayer.userName)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(secondaryInk)

                    Text(prayer.customText ?? prayer.categoryTitle)
                        .font(.system(size: 12.5, weight: .regular))
                        .foregroundStyle(primaryInk)
                        .lineSpacing(2)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 0)

            // Bottom Minimalist Footer + Interactive Home Screen Pills
            HStack(alignment: .center, spacing: 6) {
                if let ayah = snap.sharedAyah {
                    Text("\(ayah.surahName) \(ayah.surahNumber):\(ayah.ayahNumber) · \(ayah.senderName)")
                        .font(.system(size: 10, weight: .medium).monospacedDigit())
                        .foregroundStyle(secondaryInk.opacity(0.76))
                        .lineLimit(1)
                } else if let prayer = snap.featuredPrayer {
                    Text(prayer.userName)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(secondaryInk.opacity(0.76))
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                if let prayer = snap.featuredPrayer {
                    Button(intent: SayAamiinIntent()) {
                        HStack(spacing: 4) {
                            if prayer.hasSaidAamiin {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 9, weight: .bold))
                            }
                            Text("Aamiin · \(prayer.aamiinCount)")
                                .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                        }
                        .foregroundStyle(prayer.hasSaidAamiin ? accentInk : primaryInk)
                        .padding(.horizontal, 10)
                        .frame(height: 24)
                        .background(hairline, in: Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                Button(intent: SendQuickNudgeIntent()) {
                    Image(systemName: justNudged ? "checkmark" : "sparkles")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(justNudged ? accentInk : primaryInk)
                        .frame(width: 26, height: 24)
                        .background(hairline, in: Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .widgetURL(URL(string: "\(CircleConfig.urlScheme)://open"))
    }

    private func compactRing(
        member: FaithCircleWidgetMemberSummary,
        size: CGFloat,
        lineWidth: CGFloat,
        primaryInk: Color,
        accentInk: Color,
        hairline: Color,
        showInitial: Bool
    ) -> some View {
        let ratio = min(1.0, max(0.0, member.completionRatio))
        return ZStack {
            Circle()
                .stroke(hairline, lineWidth: lineWidth)
                .frame(width: size, height: size)

            Circle()
                .trim(from: 0, to: max(0.06, ratio))
                .stroke(
                    member.isReadingNow ? Color.green : accentInk,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .frame(width: size, height: size)
                .widgetAccentable()

            if showInitial {
                Text(String(member.firstName.prefix(1)).uppercased())
                    .font(.system(size: max(8, size * 0.40), weight: .semibold))
                    .foregroundStyle(primaryInk)
            }
        }
    }
}

// MARK: - 3. Widget Configuration ("Circle")

struct FaithCircleWidget: Widget {
    let kind: String = "FaithCircleWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FaithCircleTimelineProvider()) { entry in
            FaithCircleWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Circle")
        .description("Shared verses, prayers, daily rings, and one-tap Aamiin on archival paper.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
