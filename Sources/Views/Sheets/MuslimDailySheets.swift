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

                    Text(statusLine(lang: lang, aligned: aligned))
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
                            L.m(
                                lang,
                                en: "Makkah bearing \(String(format: "%.1f°", bearing))",
                                id: "Arah Makkah \(String(format: "%.1f°", bearing))",
                                nl: "Richting Mekka \(String(format: "%.1f°", bearing))",
                                fr: "Direction La Mecque \(String(format: "%.1f°", bearing))",
                                de: "Richtung Mekka \(String(format: "%.1f°", bearing))",
                                zh: "麦加方位角 \(String(format: "%.1f°", bearing))",
                                ja: "マッカ方位 \(String(format: "%.1f°", bearing))"
                            )
                        )
                        .font(.system(size: 11.5).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                    }

                    Spacer()

                    Button {
                        QuranHaptics.selection()
                        qibla.requestGPSForPrayerTimes { city in
                            store.prayerCityPresetID = PrayerCityPreset.gpsID
                            store.showToast(
                                L.m(lang, en: "Updated to \(city)", id: "Diperbarui ke \(city)", nl: "Bijgewerkt naar \(city)", fr: "Mis à jour : \(city)", de: "Aktualisiert auf \(city)", zh: "已更新为 \(city)", ja: "\(city) に更新しました")
                            )
                        }
                    } label: {
                        HStack(spacing: 6) {
                            if qibla.isLocatingGPS {
                                ProgressView().controlSize(.mini).tint(t.accent)
                            } else {
                                Image(systemName: "location.fill")
                                    .font(.system(size: 11.5, weight: .semibold))
                            }
                            Text(L.m(lang, en: "Use GPS", id: "Pakai GPS", nl: "Gebruik GPS", fr: "Utiliser GPS", de: "GPS nutzen", zh: "使用定位", ja: "GPSを使用"))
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

    private func statusLine(lang: AppLanguage, aligned: Bool) -> String {
        if !qibla.hasLiveHeading {
            return L.m(
                lang,
                en: "Hold iPhone flat to align live compass",
                id: "Letakkan iPhone mendatar untuk kompas aktif",
                nl: "Houd je iPhone vlak om het kompas uit te lijnen",
                fr: "Tenez l’iPhone à plat pour aligner la boussole",
                de: "iPhone flach halten, um den Kompass auszurichten",
                zh: "请将 iPhone 平放以校准实时指南针",
                ja: "iPhoneを水平に持ってコンパスを合わせてください"
            )
        }
        if aligned {
            return L.m(
                lang,
                en: "Aligned toward Al-Ka'bah",
                id: "Tepat menghadap Ka'bah",
                nl: "Uitgelijnd richting de Ka'bah",
                fr: "Aligné vers la Ka'bah",
                de: "Ausgerichtet zur Ka'bah",
                zh: "已正对麦加克尔白方向",
                ja: "カアバの方向と一致しています"
            )
        }
        let offset = Int(qibla.angularOffsetToQibla.rounded())
        if offset > 0 {
            return L.m(
                lang,
                en: "Turn \(offset)° right",
                id: "Putar \(offset)° ke kanan",
                nl: "Draai \(offset)° naar rechts",
                fr: "Tournez de \(offset)° à droite",
                de: "\(offset)° nach rechts drehen",
                zh: "向右转动 \(offset)°",
                ja: "右へ \(offset)° 回転"
            )
        } else {
            let deg = abs(offset)
            return L.m(
                lang,
                en: "Turn \(deg)° left",
                id: "Putar \(deg)° ke kiri",
                nl: "Draai \(deg)° naar links",
                fr: "Tournez de \(deg)° à gauche",
                de: "\(deg)° nach links drehen",
                zh: "向左转动 \(deg)°",
                ja: "左へ \(deg)° 回転"
            )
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
        let readCount = store.readPagesAllTime.count
        let remainingPages = max(0, 604 - readCount)
        let dailyTarget = max(1, store.dailyPageGoal)
        let todayDone = store.readPagesToday.count
        let todayFraction = min(1.0, Double(todayDone) / Double(dailyTarget))
        let daysLeft = Int(ceil(Double(max(1, remainingPages)) / Double(dailyTarget)))
        let estDate = Calendar.current.date(byAdding: .day, value: daysLeft, to: Date()) ?? Date()
        let resumePage = store.lastRead?.page ?? 1
        let estFormatted = QuranCachedDateFormatter.mediumDate(
            from: estDate,
            localeID: lang.localeIdentifier
        )

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: L.m(lang, en: "Khatam Planner", id: "Rencana Khatam", nl: "Khatam-planner", fr: "Planificateur Khatam", de: "Khatam-Planer", zh: "通读计划", ja: "ハタム計画"),
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 15) {
                // Today's Quiet Progress Card
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(L.m(lang, en: "Today's Pace", id: "Target Hari Ini", nl: "Doel van vandaag", fr: "Rythme du jour", de: "Heutiges Ziel", zh: "今日进度", ja: "今日のペース"))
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
                                ? L.m(lang, en: "Khatam completed", id: "Alhamdulillah khatam", nl: "Khatam voltooid", fr: "Khatam accompli", de: "Khatam abgeschlossen", zh: "已完成全经通读", ja: "ハタム達成")
                                : L.m(lang, en: "Est. completion \(estFormatted)", id: "Estimasi selesai \(estFormatted)", nl: "Verwacht klaar \(estFormatted)", fr: "Fin estimée \(estFormatted)", de: "Voraussichtlich \(estFormatted)", zh: "预计完成：\(estFormatted)", ja: "完了予定：\(estFormatted)")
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
                                Text(L.m(lang, en: "\(p.days) Days", id: "\(p.days) Hari", nl: "\(p.days) Dagen", fr: "\(p.days) Jours", de: "\(p.days) Tage", zh: "\(p.days) 天", ja: "\(p.days) 日間"))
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

                // Custom Daily Page Horizontal Wheel Picker
                VStack(alignment: .leading, spacing: 9) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(L.dailyGoal(lang))
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text(L.pagesPerDay(lang, store.dailyPageGoal))
                            .font(.system(size: 13, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .contentTransition(.numericText())
                    }

                    QuranHorizontalWheelPicker(
                        options: (1...40).map { QuranHorizontalWheelOption(value: $0, label: "\($0)") },
                        selection: $store.dailyPageGoal,
                        density: .numeric,
                        height: 36
                    )
                }
                .padding(.horizontal, 15)
                .padding(.vertical, 12)
                .quranEditorialSurface(cornerRadius: 16)

                QuranPrimaryPill(
                    title: L.m(lang, en: "Continue From Page \(resumePage)", id: "Lanjut Halaman \(resumePage)", nl: "Verder vanaf pagina \(resumePage)", fr: "Continuer page \(resumePage)", de: "Weiter ab Seite \(resumePage)", zh: "从第 \(resumePage) 页继续", ja: "\(resumePage) ページから続ける"),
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

