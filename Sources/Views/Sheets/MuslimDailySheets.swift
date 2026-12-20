import SwiftUI
import CoreLocation

// MARK: - 1. Minimalist Apple-Compass-Grade Qibla Finder & Live GPS Sheet

struct QiblaCompassSheet: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var qibla: QuranQiblaService
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let snap = QuranPrayerCalculator.snapshot(presetID: store.prayerCityPresetID)
        let bearing = snap.qiblaBearingDegrees
        let aligned = qibla.isAlignedToQibla
        let dialHighlight = aligned ? Color(red: 0.16, green: 0.72, blue: 0.48) : t.accent

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: L.qiblaTitle(lang),
                onClose: { dismiss() }
            )
        } content: {
            VStack(spacing: 18) {
                // Status & Live Bearing Readout
                VStack(spacing: 4) {
                    Text("\(Int(bearing.rounded()))° \(snap.qiblaCardinalLabel)")
                        .font(.system(size: 28, weight: .semibold).monospacedDigit())
                        .tracking(-0.6)
                        .foregroundStyle(aligned ? dialHighlight : t.primaryInk)
                        .contentTransition(.numericText())

                    Text(statusLine(isEN: isEN, aligned: aligned))
                        .font(.system(size: 12.5, weight: aligned ? .semibold : .regular))
                        .foregroundStyle(aligned ? dialHighlight : t.secondaryInk)
                }

                // Precision Minimalist 72-Tick Compass Dial (Unwrapped smooth rotation across 359° <-> 1°)
                ZStack {
                    // Fixed Top Device Lubber Line (Phone's forward direction)
                    VStack(spacing: 0) {
                        Capsule(style: .continuous)
                            .fill(aligned ? dialHighlight : t.primaryInk)
                            .frame(width: 2.5, height: 14)
                        Spacer()
                    }
                    .frame(width: 236, height: 236)

                    // Rotating Compass Rose
                    ZStack {
                        Circle()
                            .fill(t.elevatedSurface)
                            .frame(width: 214, height: 214)
                            .overlay(
                                Circle()
                                    .strokeBorder(aligned ? dialHighlight.opacity(0.65) : t.hairline, lineWidth: aligned ? 1.5 : 0.85)
                            )

                        // 72 Precision Ticks (Every 5°)
                        ForEach(0..<72, id: \.self) { idx in
                            let isCardinal = (idx % 18 == 0)
                            let isMajor = (idx % 6 == 0)
                            Rectangle()
                                .fill(
                                    idx == 0
                                        ? Color.red.opacity(0.82)
                                        : (isCardinal ? t.primaryInk.opacity(0.75) : t.strongHairline)
                                )
                                .frame(
                                    width: isCardinal ? 1.6 : (isMajor ? 1.1 : 0.7),
                                    height: isCardinal ? 11 : (isMajor ? 7.5 : 4.5)
                                )
                                .offset(y: -96)
                                .rotationEffect(.degrees(Double(idx) * 5.0))
                        }

                        // Cardinal Labels (N, E, S, W)
                        cardinalMarker("N", angle: 0, color: Color.red.opacity(0.85))
                        cardinalMarker("E", angle: 90, color: t.secondaryInk)
                        cardinalMarker("S", angle: 180, color: t.secondaryInk)
                        cardinalMarker("W", angle: 270, color: t.secondaryInk)

                        // Qibla Bearing Pointer Arm (Points directly toward Al-Ka'bah on the dial)
                        ZStack {
                            // Subtle guide line from center to Ka'bah pointer
                            VStack(spacing: 0) {
                                TrianglePointerShape()
                                    .fill(dialHighlight)
                                    .frame(width: 12, height: 14)
                                Rectangle()
                                    .fill(
                                        LinearGradient(
                                            colors: [dialHighlight, dialHighlight.opacity(0.08)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(width: 1.8, height: 56)
                                Spacer()
                            }
                            .padding(.top, 16)
                        }
                        .frame(width: 214, height: 214)
                        .rotationEffect(.degrees(bearing))
                    }
                    .rotationEffect(.degrees(qibla.hasLiveHeading ? qibla.continuousDialRotation : 0))
                    .animation(.interpolatingSpring(mass: 0.45, stiffness: 210, damping: 23), value: qibla.continuousDialRotation)

                    // Center Minimalist Ka'bah Architectural Cube Mark
                    ZStack {
                        Circle()
                            .fill(t.insetSurface)
                            .frame(width: 36, height: 36)
                            .overlay(Circle().strokeBorder(t.hairline, lineWidth: 0.8))

                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(aligned ? dialHighlight : t.primaryInk)
                            .frame(width: 12, height: 12)
                            .overlay(alignment: .top) {
                                Rectangle()
                                    .fill(t.softGold)
                                    .frame(height: 2.2)
                                    .padding(.top, 2.5)
                            }
                    }
                }
                .padding(.vertical, 2)

                // Location & GPS Precision Footer
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.prayerCityPresetID == PrayerCityPreset.gpsID ? "GPS · \(snap.preset.cityName)" : snap.preset.cityName)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text(
                            isEN
                                ? "Makkah bearing \(String(format: "%.1f°", bearing))"
                                : "Arah Makkah \(String(format: "%.1f°", bearing))"
                        )
                        .font(.system(size: 11.5).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                    }

                    Spacer()

                    Button {
                        QuranHaptics.selection()
                        qibla.requestGPSForPrayerTimes { city in
                            store.prayerCityPresetID = PrayerCityPreset.gpsID
                            store.showToast(isEN ? "Updated to \(city)" : "Diperbarui ke \(city)")
                        }
                    } label: {
                        HStack(spacing: 6) {
                            if qibla.isLocatingGPS {
                                ProgressView().controlSize(.mini).tint(t.accent)
                            } else {
                                Image(systemName: "location.fill")
                                    .font(.system(size: 11.5, weight: .semibold))
                            }
                            Text(isEN ? "Use GPS" : "Pakai GPS")
                                .font(.system(size: 12.5, weight: .semibold))
                        }
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 13)
                        .frame(height: 34)
                        .background(t.accent.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(14)
                .quranEditorialSurface(cornerRadius: 16)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 18)
        }
        .onAppear {
            qibla.startCompass(qiblaBearing: bearing)
        }
        .onChange(of: store.prayerCityPresetID) { _, nextID in
            let nextSnap = QuranPrayerCalculator.snapshot(presetID: nextID)
            qibla.updateTargetQibla(nextSnap.qiblaBearingDegrees)
        }
        .onDisappear {
            qibla.stopCompass()
        }
    }

    private func cardinalMarker(_ label: String, angle: Double, color: Color) -> some View {
        Text(label)
            .font(.system(size: 11.5, weight: .bold))
            .foregroundStyle(color)
            .offset(y: -74)
            .rotationEffect(.degrees(angle))
    }

    private func statusLine(isEN: Bool, aligned: Bool) -> String {
        if !qibla.hasLiveHeading {
            return isEN ? "Hold iPhone flat to align live compass" : "Letakkan iPhone mendatar untuk kompas aktif"
        }
        if aligned {
            return isEN ? "Aligned toward Al-Ka'bah" : "Tepat menghadap Ka'bah"
        }
        let offset = Int(qibla.angularOffsetToQibla.rounded())
        if offset > 0 {
            return isEN ? "Turn \(offset)° right" : "Putar \(offset)° ke kanan"
        } else {
            return isEN ? "Turn \(abs(offset))° left" : "Putar \(abs(offset))° ke kiri"
        }
    }
}

private struct TrianglePointerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}



// MARK: - 3. Quiet Khatam Planner Sheet (30 / 60 / 90 Days or Custom Pages/Day)

struct KhatamPlannerSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    private let presets: [(days: Int, pages: Int)] = [
        (30, 20),
        (60, 10),
        (90, 7)
    ]

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let readCount = store.readPagesAllTime.count
        let remainingPages = max(0, 604 - readCount)
        let dailyTarget = max(1, store.dailyPageGoal)
        let todayDone = store.readPagesToday.count
        let todayFraction = min(1.0, Double(todayDone) / Double(dailyTarget))
        let daysLeft = Int(ceil(Double(max(1, remainingPages)) / Double(dailyTarget)))
        let estDate = Calendar.current.date(byAdding: .day, value: daysLeft, to: Date()) ?? Date()
        let resumePage = store.lastRead?.page ?? 1

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: isEN ? "Khatam Planner" : "Rencana Khatam",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 15) {
                // Today's Quiet Progress Card
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(isEN ? "Today's Pace" : "Target Hari Ini")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                        Spacer()
                        Text("\(todayDone) / \(dailyTarget) \(L.pagesFull(lang))")
                            .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(todayDone >= dailyTarget ? t.accent : t.primaryInk)
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(t.accent)
                                .frame(width: max(todayDone > 0 ? 8 : 0, geo.size.width * todayFraction))
                                .animation(QuranLiquidSpring.morph, value: todayFraction)
                        }
                    }
                    .frame(height: 5)

                    HStack {
                        Text(
                            remainingPages == 0
                                ? (isEN ? "Khatam completed" : "Alhamdulillah khatam")
                                : (isEN
                                    ? "Est. completion \(estDate.formatted(.dateTime.day().month(.abbreviated).year()))"
                                    : "Estimasi selesai \(estDate.formatted(.dateTime.day().month(.abbreviated).year()))")
                        )
                        .font(.system(size: 11.5))
                        .foregroundStyle(t.secondaryInk)

                        Spacer()

                        if store.streakDays > 0 {
                            Text("\(store.streakDays)\(L.daysUnit(lang)) \(L.streak(lang).lowercased())")
                                .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.accent)
                        }
                    }
                }
                .padding(16)
                .quranEditorialSurface(cornerRadius: 18)

                // Clean Target Presets (30d / 60d / 90d)
                HStack(spacing: 8) {
                    ForEach(presets, id: \.days) { p in
                        let selected = (store.dailyPageGoal == p.pages)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                store.khatamTargetDays = p.days
                                store.dailyPageGoal = p.pages
                            }
                        } label: {
                            VStack(spacing: 2) {
                                Text(isEN ? "\(p.days) Days" : "\(p.days) Hari")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(selected ? t.accent : t.primaryInk)
                                Text("\(p.pages) \(L.pagesUnit(lang))/\(L.daysUnit(lang))")
                                    .font(.system(size: 11).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(selected ? t.accent.opacity(0.12) : t.elevatedSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(selected ? t.accent.opacity(0.75) : t.hairline, lineWidth: selected ? 1.25 : 0.8)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Custom Daily Page Stepper
                HStack {
                    Text(L.dailyGoal(lang))
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                    Spacer()
                    Stepper(value: $store.dailyPageGoal, in: 1...40) {
                        Text(L.pagesPerDay(lang, store.dailyPageGoal))
                            .font(.system(size: 13, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .padding(.trailing, 6)
                    }
                    .fixedSize()
                }
                .padding(.horizontal, 15)
                .padding(.vertical, 11)
                .quranEditorialSurface(cornerRadius: 16)

                QuranPrimaryPill(
                    title: isEN ? "Continue From Page \(resumePage)" : "Lanjut Halaman \(resumePage)",
                    glyph: .mushafBook
                ) {
                    QuranHaptics.light()
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                        if let lr = store.lastRead {
                            store.openSurah(lr.surahNumber, ayah: lr.ayahNumber, page: lr.page)
                        } else if let pData = repository.pageData(resumePage), let seg = pData.segments.first {
                            store.openSurah(seg.surahNumber, ayah: seg.ayahs.first?.number, page: resumePage)
                        } else {
                            store.openLastRead()
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 18)
        }
    }
}

