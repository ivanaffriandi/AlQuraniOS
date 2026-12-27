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
        s.circleName = "Circle Subuh"
        s.inviteCode = "FAJR06"
        s.maxMembers = CircleConfig.maxCircleMembers
        s.liveReadersCount = 1
        s.awakeFajrCount = 3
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
            translationSnippet: "For indeed, with hardship comes ease.",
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
            aamiinCount: 4,
            hasSaidAamiin: false
        )
        return s
    }
}

// MARK: - 2. Playful Editorial Color-Block Circle Widget View (Zero Drop Shadows, Tilted Stickers & Split-Pills!)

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

    private var isTintedOrClear: Bool {
        renderingMode != .fullColor
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                smallEditorialColorBlockWidget
            default:
                mediumEditorialColorBlockWidget
            }
        }
        .containerBackground(for: .widget) {
            widgetEditorialBackdrop
        }
    }

    // MARK: - Full-Bleed Editorial Color-Block Backdrop (`creamCanvas` + Layered Dome Accent or `deepTeal`)

    @ViewBuilder
    private var widgetEditorialBackdrop: some View {
        if isTintedOrClear {
            Color.clear
        } else if family == .systemSmall {
            ZStack(alignment: .bottom) {
                (isDarkResolved ? CirclePalette.deepTeal : CirclePalette.creamCanvas)

                // Playful Layered Mustard + Coral/Teal Dome Wave at Bottom of Small Widget
                CircleConvexDomeShape(archRise: 24)
                    .fill(isDarkResolved ? CirclePalette.deepTealShade : CirclePalette.warmSand)
                    .frame(height: 78)
            }
        } else {
            if isDarkResolved {
                CircleOrganicTealBackdrop()
            } else {
                ZStack(alignment: .topTrailing) {
                    CirclePalette.creamCanvas

                    // Subtle WarmSand Organic Arch Accent in Top-Right Corner
                    Circle()
                        .fill(CirclePalette.warmSand)
                        .frame(width: 150, height: 150)
                        .offset(x: 48, y: -56)
                }
            }
        }
    }

    // MARK: - `.systemSmall`: Oversized Number / Tilted Sticker + Overlapping Avatars + Interactive Pill

    private var smallEditorialColorBlockWidget: some View {
        let snap = entry.snapshot
        let avgPct: Int = snap.members.isEmpty
            ? 0
            : Int(((snap.members.reduce(0.0) { $0 + $1.completionRatio } / Double(snap.members.count)) * 100.0).rounded())

        let primaryInk: Color = isTintedOrClear ? .primary : (isDarkResolved ? CirclePalette.creamCanvas : CirclePalette.inkBlack)
        let mutedInk: Color = isTintedOrClear ? .secondary : (isDarkResolved ? CirclePalette.mintSoft.opacity(0.85) : CirclePalette.inkMuted)

        let deepLink: URL = {
            if let ayah = snap.sharedAyah {
                return URL(string: "\(CircleConfig.urlScheme)://ayah/\(ayah.surahNumber)/\(ayah.ayahNumber)")
                    ?? URL(string: "\(CircleConfig.urlScheme)://open")!
            }
            return URL(string: "\(CircleConfig.urlScheme)://open")!
        }()

        return VStack(alignment: .leading, spacing: 5) {
            // Top Row: Live Black/Coral Pill + Tilted Mustard Sticker Tag
            HStack(alignment: .center, spacing: 4) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(snap.liveReadersCount > 0 ? CirclePalette.coralRose : CirclePalette.deepTeal)
                        .frame(width: 6.5, height: 6.5)

                    Text(snap.circleName)
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundStyle(primaryInk)
                        .lineLimit(1)
                }

                Spacer(minLength: 2)

                if let ayah = snap.sharedAyah {
                    widgetStickerPill(
                        text: "#\(ayah.surahNumber):\(ayah.ayahNumber)",
                        fill: CirclePalette.mustardGold,
                        textColor: CirclePalette.inkBlack,
                        angle: 5
                    )
                } else {
                    widgetStickerPill(
                        text: "\(snap.members.count)/\(snap.maxMembers)",
                        fill: CirclePalette.mintSoft,
                        textColor: CirclePalette.inkBlack,
                        angle: -4
                    )
                }
            }

            Spacer(minLength: 0)

            // Centerpiece: Vibrant Coral Ayah Block OR Manual Prayer OR Giant Expressive Percentage!
            if let ayah = snap.sharedAyah {
                VStack(alignment: .leading, spacing: 3) {
                    Text(ayah.arabicSnippet)
                        .font(.custom("AmiriQuran-Regular", size: 15.5))
                        .foregroundStyle(isTintedOrClear ? .primary : CirclePalette.creamCanvas)
                        .multilineTextAlignment(.trailing)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .trailing)

                    Text(ayah.translationSnippet)
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .foregroundStyle(isTintedOrClear ? .secondary : CirclePalette.creamCanvas.opacity(0.94))
                        .lineLimit(2)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(isTintedOrClear ? Color.primary.opacity(0.12) : CirclePalette.coralRose)
                )
            } else {
                Text("\(avgPct)%")
                    .font(.system(size: 38, weight: .heavy, design: .rounded).monospacedDigit())
                    .tracking(-1.4)
                    .foregroundStyle(primaryInk)
                    .widgetAccentable()

                Text(
                    AppLanguage.m(
                        lang,
                        en: "Circle rhythm today",
                        id: "Irama Circle hari ini",
                        nl: "Circle vandaag",
                        fr: "Rythme du jour",
                        de: "Kreis heute",
                        zh: "今日共修进度",
                        ja: "今日のサークル"
                    )
                )
                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                .foregroundStyle(mutedInk)
                .lineLimit(1)
            }

            Spacer(minLength: 0)

            // Bottom Row: Overlapping Color-Blocked Member Circles + Interactive InkBlack Aamiin/Salam Pill
            HStack(alignment: .center, spacing: 4) {
                HStack(spacing: -6) {
                    ForEach(Array(snap.members.prefix(4).enumerated()), id: \.element.id) { idx, m in
                        ZStack {
                            Circle()
                                .fill(isTintedOrClear ? Color.primary.opacity(0.18) : CirclePalette.avatarBlockColor(index: idx))
                                .frame(width: 22, height: 22)
                                .overlay(
                                    Circle()
                                        .strokeBorder(isDarkResolved ? CirclePalette.deepTeal : CirclePalette.creamCanvas, lineWidth: 1.6)
                                )
                            Text(String(m.firstName.prefix(1)).uppercased())
                                .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                                .foregroundStyle(isTintedOrClear ? .primary : CirclePalette.inkBlack)
                        }
                    }
                }

                Spacer(minLength: 2)

                if let prayer = snap.featuredPrayer {
                    Button(intent: SayAamiinIntent()) {
                        HStack(spacing: 3) {
                            Image(systemName: prayer.hasSaidAamiin ? "heart.fill" : "sparkles")
                                .font(.system(size: 8.5, weight: .black))
                                .foregroundStyle(prayer.hasSaidAamiin ? CirclePalette.coralRose : CirclePalette.mustardGold)
                            Text("\(prayer.aamiinCount)")
                                .font(.system(size: 10.5, weight: .heavy, design: .rounded).monospacedDigit())
                                .foregroundStyle(isTintedOrClear ? .primary : (prayer.hasSaidAamiin ? CirclePalette.inkBlack : CirclePalette.creamCanvas))
                        }
                        .padding(.horizontal, 9)
                        .frame(height: 23)
                        .background(
                            isTintedOrClear
                                ? Color.primary.opacity(0.16)
                                : (prayer.hasSaidAamiin ? CirclePalette.mustardGold : CirclePalette.inkBlack),
                            in: Capsule(style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                } else {
                    Button(intent: SendQuickNudgeIntent()) {
                        Image(systemName: "hand.wave.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(isTintedOrClear ? .primary : CirclePalette.creamCanvas)
                            .frame(width: 26, height: 23)
                            .background(
                                isTintedOrClear ? Color.primary.opacity(0.16) : CirclePalette.inkBlack,
                                in: Capsule(style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetURL(deepLink)
    }

    // MARK: - `.systemMedium`: Dual-Block Editorial Bento (`coralRose` Sticker Card + Mini Split-Pills & Interactive Buttons!)

    private var mediumEditorialColorBlockWidget: some View {
        let snap = entry.snapshot
        let justNudged = (Date().timeIntervalSince1970 - snap.lastWidgetNudgeFeedbackAt) < 45
        let avgPct: Int = snap.members.isEmpty
            ? 0
            : Int(((snap.members.reduce(0.0) { $0 + $1.completionRatio } / Double(snap.members.count)) * 100.0).rounded())

        let primaryInk: Color = isTintedOrClear ? .primary : (isDarkResolved ? CirclePalette.creamCanvas : CirclePalette.inkBlack)
        let mutedInk: Color = isTintedOrClear ? .secondary : (isDarkResolved ? CirclePalette.mintSoft.opacity(0.84) : CirclePalette.inkMuted)

        return HStack(spacing: 10) {
            // LEFT BLOCK (~57%): Vibrant `coralRose` Card with Tilted Sticker Tags + Shared Ayah / Manual Doa
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(isTintedOrClear ? Color.primary.opacity(0.10) : CirclePalette.coralRose)
                    .overlay(
                        CircleDecorativeCornerLoop()
                            .stroke(
                                CirclePalette.creamCanvas.opacity(isTintedOrClear ? 0.0 : 0.25),
                                style: StrokeStyle(lineWidth: 1.3, lineCap: .round)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    )

                VStack(alignment: .leading, spacing: 5) {
                    // Top Sticker Strip inside Coral Card
                    HStack(spacing: 5) {
                        if let ayah = snap.sharedAyah {
                            Text("\(ayah.surahNumber):\(ayah.ayahNumber)")
                                .font(.system(size: 10, weight: .heavy, design: .rounded).monospacedDigit())
                                .foregroundStyle(isTintedOrClear ? .primary : CirclePalette.creamCanvas)
                                .padding(.horizontal, 7.5)
                                .frame(height: 20)
                                .background(
                                    isTintedOrClear ? Color.primary.opacity(0.18) : CirclePalette.inkBlack,
                                    in: Capsule(style: .continuous)
                                )

                            let tagTitle: String = {
                                if let raw = ayah.reflectionTagRaw,
                                   let tag = FaithCircleReflectionTag(rawValue: raw) {
                                    return "#\(tag.title(for: lang).replacingOccurrences(of: " ", with: ""))"
                                }
                                return "#\(ayah.surahName.replacingOccurrences(of: " ", with: ""))"
                            }()

                            widgetStickerPill(
                                text: tagTitle,
                                fill: CirclePalette.blushSoft,
                                textColor: CirclePalette.inkBlack,
                                angle: -5
                            )
                        } else {
                            widgetStickerPill(
                                text: AppLanguage.m(lang, en: "#Prayers", id: "#TitipDoa", nl: "#Dua", fr: "#Dua", de: "#Dua", zh: "#祈祷", ja: "#祈り"),
                                fill: CirclePalette.mustardGold,
                                textColor: CirclePalette.inkBlack,
                                angle: -5
                            )
                        }

                        Spacer(minLength: 0)
                    }

                    Spacer(minLength: 0)

                    if let ayah = snap.sharedAyah {
                        let ayahURL = URL(string: "\(CircleConfig.urlScheme)://ayah/\(ayah.surahNumber)/\(ayah.ayahNumber)")
                            ?? URL(string: "\(CircleConfig.urlScheme)://open")!

                        Link(destination: ayahURL) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(ayah.arabicSnippet)
                                    .font(.custom("AmiriQuran-Regular", size: 16))
                                    .foregroundStyle(isTintedOrClear ? .primary : CirclePalette.creamCanvas)
                                    .multilineTextAlignment(.trailing)
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .trailing)

                                Text(ayah.translationSnippet)
                                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(isTintedOrClear ? .secondary : CirclePalette.creamCanvas.opacity(0.95))
                                    .lineSpacing(1.2)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                        }
                    } else if let prayer = snap.featuredPrayer {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(prayer.userName)
                                .font(.system(size: 10, weight: .heavy, design: .rounded))
                                .foregroundStyle(isTintedOrClear ? .secondary : CirclePalette.blushSoft)

                            Text(prayer.customText ?? prayer.categoryTitle)
                                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                .foregroundStyle(isTintedOrClear ? .primary : CirclePalette.creamCanvas)
                                .lineLimit(2)
                        }
                    }

                    Spacer(minLength: 0)

                    // Bottom Action inside Coral Card: Interactive InkBlack `Aamiin` Pill!
                    HStack(spacing: 6) {
                        if let prayer = snap.featuredPrayer {
                            Button(intent: SayAamiinIntent()) {
                                HStack(spacing: 4) {
                                    Image(systemName: prayer.hasSaidAamiin ? "heart.fill" : "hand.tap.fill")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(prayer.hasSaidAamiin ? CirclePalette.coralRose : CirclePalette.mustardGold)
                                    Text("Aamiin · \(prayer.aamiinCount)")
                                        .font(.system(size: 10.5, weight: .heavy, design: .rounded).monospacedDigit())
                                        .foregroundStyle(isTintedOrClear ? .primary : (prayer.hasSaidAamiin ? CirclePalette.inkBlack : CirclePalette.creamCanvas))
                                }
                                .padding(.horizontal, 10)
                                .frame(height: 23)
                                .background(
                                    isTintedOrClear
                                        ? Color.primary.opacity(0.18)
                                        : (prayer.hasSaidAamiin ? CirclePalette.mustardGold : CirclePalette.inkBlack),
                                    in: Capsule(style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                        } else if let ayah = snap.sharedAyah {
                            Text(ayah.senderName)
                                .font(.system(size: 10, weight: .heavy, design: .rounded))
                                .foregroundStyle(isTintedOrClear ? .primary : CirclePalette.inkBlack)
                                .padding(.horizontal, 8)
                                .frame(height: 20)
                                .background(
                                    isTintedOrClear ? Color.primary.opacity(0.14) : CirclePalette.creamCanvas.opacity(0.92),
                                    in: Capsule(style: .continuous)
                                )
                        }

                        Spacer(minLength: 0)
                    }
                }
                .padding(11)
            }
            .frame(maxWidth: .infinity)

            // RIGHT BLOCK (~43%): Giant Expressive % + Mini Split-Pill Member Strip + Interactive Salam Button!
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top, spacing: 4) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(avgPct)%")
                            .font(.system(size: 27, weight: .heavy, design: .rounded).monospacedDigit())
                            .tracking(-1.0)
                            .foregroundStyle(primaryInk)
                            .widgetAccentable()

                        Text(snap.circleName)
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                            .foregroundStyle(mutedInk)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 2)

                    // Interactive Quick Nudge / Salam Button
                    Button(intent: SendQuickNudgeIntent()) {
                        ZStack {
                            Circle()
                                .fill(
                                    isTintedOrClear
                                        ? Color.primary.opacity(0.16)
                                        : (justNudged ? CirclePalette.mintSoft : CirclePalette.mustardGold)
                                )
                                .frame(width: 28, height: 28)

                            Image(systemName: justNudged ? "checkmark" : "hand.wave.fill")
                                .font(.system(size: 11, weight: .black))
                                .foregroundStyle(isTintedOrClear ? .primary : CirclePalette.inkBlack)
                        }
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 0)

                // Playful Mini Split-Pill Member Rows (Exact Right Reference Screen Aesthetic in Miniature!)
                VStack(spacing: 5) {
                    ForEach(Array(snap.members.prefix(2).enumerated()), id: \.element.id) { idx, member in
                        widgetMiniSplitPillRow(member: member, index: idx)
                    }
                }

                // Bottom Khatam / Remaining Members Strip
                HStack(spacing: 4) {
                    if let khatamSub = snap.khatamSubtitle, !khatamSub.isEmpty {
                        widgetStickerPill(
                            text: "Juz \(khatamSub)",
                            fill: CirclePalette.mintSoft,
                            textColor: CirclePalette.inkBlack,
                            angle: 2.5
                        )
                    }

                    Spacer(minLength: 2)

                    if snap.members.count > 2 {
                        Text("+\(snap.members.count - 2)")
                            .font(.system(size: 10, weight: .heavy, design: .rounded).monospacedDigit())
                            .foregroundStyle(mutedInk)
                    }
                }
            }
            .frame(width: 132)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .widgetURL(URL(string: "\(CircleConfig.urlScheme)://open"))
    }

    private func widgetMiniSplitPillRow(member: FaithCircleWidgetMemberSummary, index: Int) -> some View {
        let pct = Int((min(1.0, max(0.0, member.completionRatio)) * 100.0).rounded())
        let pillFill: Color = index == 0 ? CirclePalette.mustardGold : CirclePalette.mintSoft

        return ZStack {
            if isTintedOrClear {
                Capsule(style: .continuous)
                    .fill(Color.primary.opacity(0.10))
            } else {
                CircleDiagonalStripeTrack()
                    .clipShape(Capsule(style: .continuous))
            }

            HStack(spacing: 4) {
                Text(member.firstName)
                    .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                    .foregroundStyle(isTintedOrClear ? .primary : CirclePalette.inkBlack)
                    .lineLimit(1)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: 24)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isTintedOrClear ? Color.primary.opacity(0.12) : pillFill)
                    )

                Text("\(pct)%")
                    .font(.system(size: 9.5, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(isTintedOrClear ? .primary : CirclePalette.inkBlack)
                    .frame(width: 28, height: 20)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isTintedOrClear ? Color.primary.opacity(0.16) : CirclePalette.creamCanvas)
                    )
                    .padding(.trailing, 3)
            }
        }
        .frame(height: 24)
    }

    private func widgetStickerPill(
        text: String,
        fill: Color,
        textColor: Color,
        angle: Double
    ) -> some View {
        Text(text)
            .font(.system(size: 9.5, weight: .heavy, design: .rounded))
            .foregroundStyle(isTintedOrClear ? .primary : textColor)
            .lineLimit(1)
            .padding(.horizontal, 7)
            .frame(height: 19)
            .background(
                isTintedOrClear ? Color.primary.opacity(0.14) : fill,
                in: Capsule(style: .continuous)
            )
            .rotationEffect(.degrees(angle))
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
        .description("Playful editorial color-block Circle progress, shared verses, and one-tap Aamiin.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
