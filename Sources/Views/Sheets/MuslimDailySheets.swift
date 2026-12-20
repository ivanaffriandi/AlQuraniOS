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
                subtitle: "\(snap.preset.cityName) · \(snap.distanceToMakkahKm.formatted()) km",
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

// MARK: - 2. Authentic Adhkar, Verbatim Qur'anic Du'as & Haptic Tasbih Drawer

struct MuslimAdhkarSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var tabNamespace

    @State private var category: AdhkarCategory = .morning
    @State private var showTasbihMode: Bool = false
    @State private var didSeedInitialCategory: Bool = false

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(showTasbihMode ? L.tasbihTitle(lang) : (isEN ? "Adhkar & Du'a" : "Dzikir & Doa"))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(t.primaryInk)
                    Text(showTasbihMode ? (isEN ? "Tactile haptic counter" : "Penghitung dzikir sentuh") : "Hisnul Muslim · Al-Qur'an")
                        .font(.system(size: 11.5))
                        .foregroundStyle(t.secondaryInk)
                }

                Spacer()

                // Toggle Haptic Tasbih Mode
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.sheetMorph) {
                        showTasbihMode.toggle()
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: showTasbihMode ? "list.bullet" : "circle.dotted")
                            .font(.system(size: 12.5, weight: .semibold))
                        Text(showTasbihMode ? L.adhkarTitle(lang) : L.tasbihTitle(lang))
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(t.accent)
                    .padding(.horizontal, 11)
                    .frame(height: 32)
                    .background(t.accent.opacity(0.12), in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    QuranHaptics.light()
                    dismiss()
                } label: {
                    QuranRoundedIcon(glyph: .closeCross, size: 12, strokeWidth: 2.1)
                        .foregroundStyle(t.secondaryInk)
                        .frame(width: 30, height: 30)
                        .background(t.insetSurface, in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 8)
        } content: {
            VStack(spacing: 12) {
                if showTasbihMode {
                    tasbihCounterBody(tokens: t, lang: lang, isEN: isEN)
                } else {
                    QuranSegmentedPillTrack {
                        ForEach(AdhkarCategory.allCases) { item in
                            let selected = (category == item)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    category = item
                                }
                            } label: {
                                Text(item.title(for: lang))
                                    .font(.system(size: 11.5, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 32)
                                    .modifier(ActiveGlassPillModifier(isActive: selected, id: "adhkarCatPill", namespace: tabNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if category == .quranicDua {
                        quranicDuaList(tokens: t, lang: lang, isEN: isEN)
                    } else {
                        adhkarCategoryList(tokens: t, lang: lang, isEN: isEN)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 2)
            .padding(.bottom, 18)
        }
        .onAppear {
            guard !didSeedInitialCategory else { return }
            didSeedInitialCategory = true
            category = store.initialAdhkarCategory ?? AdhkarCategory.recommendedForCurrentHour()
            store.initialAdhkarCategory = nil
        }
    }

    private func adhkarCategoryList(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let items = QuranDailyMuslimLibrary.entries(for: category)
        return VStack(spacing: 10) {
            ForEach(items) { entry in
                let count = store.adhkarCountsToday[entry.id] ?? 0
                let isDone = (count >= entry.targetCount)

                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .center, spacing: 8) {
                        Text(entry.title(for: lang))
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)

                        Spacer()

                        if let sNum = entry.surahNumber, let aNum = entry.ayahNumber {
                            Button {
                                QuranHaptics.light()
                                dismiss()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
                                    let p = repository.ayah(surah: sNum, ayah: aNum)?.page
                                    store.openSurah(sNum, ayah: aNum, page: p)
                                }
                            } label: {
                                Text("\(sNum):\(aNum)")
                                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.secondaryInk)
                                    .padding(.horizontal, 8)
                                    .frame(height: 24)
                                    .background(t.insetSurface, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }

                        // Tactile Inline Counter Pill
                        Button {
                            withAnimation(QuranLiquidSpring.morph) {
                                store.incrementAdhkar(id: entry.id, target: entry.targetCount)
                            }
                        } label: {
                            HStack(spacing: 4) {
                                if isDone {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .bold))
                                }
                                Text("\(min(count, entry.targetCount))/\(entry.targetCount)")
                                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                    .contentTransition(.numericText())
                            }
                            .foregroundStyle(isDone ? t.primaryButtonLabel : t.accent)
                            .padding(.horizontal, 10)
                            .frame(height: 26)
                            .background(isDone ? t.accent : t.accent.opacity(0.13), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    QuranArabicText(
                        text: entry.arabic,
                        font: store.arabicFontChoice.swiftUIFont(size: max(22, store.arabicFontSize - 5)),
                        color: t.primaryInk,
                        lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8)
                    )

                    Text(entry.translation(for: lang))
                        .font(.system(size: 12.5))
                        .foregroundStyle(t.secondaryInk)
                        .lineSpacing(3.4)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(entry.source(for: lang))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.70))
                }
                .padding(15)
                .quranEditorialSurface(cornerRadius: 18)
                .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .onTapGesture {
                    withAnimation(QuranLiquidSpring.morph) {
                        store.incrementAdhkar(id: entry.id, target: entry.targetCount)
                    }
                }
            }
        }
    }

    private func quranicDuaList(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        VStack(spacing: 10) {
            ForEach(QuranDailyMuslimLibrary.quranicDuas) { ref in
                if let s = repository.surah(ref.surah),
                   let a = repository.ayah(surah: ref.surah, ayah: ref.ayah) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            VStack(alignment: .leading, spacing: 1.5) {
                                Text(ref.label(for: lang))
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                Text("QS. \(s.name) · \(s.number):\(a.number)")
                                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                                    .foregroundStyle(t.accent)
                            }

                            Spacer()

                            Button {
                                QuranHaptics.selection()
                                dismiss()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                                    store.startNoteWithQuote(surah: s, ayah: a)
                                }
                            } label: {
                                Image(systemName: "pencil.line")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                                    .frame(width: 28, height: 28)
                                    .background(t.insetSurface, in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                QuranHaptics.light()
                                dismiss()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
                                    store.openSurah(s.number, ayah: a.number, page: a.page)
                                }
                            } label: {
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                    .frame(width: 28, height: 28)
                                    .background(t.accent.opacity(0.12), in: Circle())
                            }
                            .buttonStyle(.plain)
                        }

                        QuranArabicText(
                            text: a.arabic,
                            font: store.arabicFontChoice.swiftUIFont(size: max(22, store.arabicFontSize - 5)),
                            color: t.primaryInk,
                            lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8)
                        )

                        Text(a.translation(for: lang))
                            .font(.system(size: 12.5))
                            .foregroundStyle(t.secondaryInk)
                            .lineSpacing(3.4)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(15)
                    .quranEditorialSurface(cornerRadius: 18)
                }
            }
        }
    }

    private func tasbihCounterBody(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let cycle = max(1, store.tasbihCycle)
        let inCycle = store.tasbihCount % cycle
        let displayProgress = (store.tasbihCount > 0 && inCycle == 0) ? 1.0 : Double(inCycle) / Double(cycle)
        let rounds = store.tasbihCount / cycle

        return VStack(spacing: 18) {
            // Target Cycle Selector (33 / 99 / 100)
            HStack(spacing: 8) {
                ForEach([33, 99, 100], id: \.self) { target in
                    let active = (store.tasbihCycle == target)
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.tasbihCycle = target
                        }
                    } label: {
                        Text("\(target)×")
                            .font(.system(size: 12.5, weight: active ? .semibold : .medium).monospacedDigit())
                            .foregroundStyle(active ? t.primaryButtonLabel : t.secondaryInk)
                            .padding(.horizontal, 14)
                            .frame(height: 30)
                            .background(active ? t.accent : t.insetSurface, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                Button {
                    QuranHaptics.light()
                    withAnimation(QuranLiquidSpring.morph) {
                        store.tasbihCount = 0
                    }
                } label: {
                    Text(L.resetLabel(lang))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .background(t.insetSurface, in: Capsule())
                }
                .buttonStyle(.plain)
            }

            // Large Eyes-Closed Tactile Tap Circle
            Button {
                let next = store.tasbihCount + 1
                withAnimation(QuranLiquidSpring.morph) {
                    store.tasbihCount = next
                }
                if next % cycle == 0 {
                    QuranHaptics.success()
                } else {
                    QuranHaptics.soft()
                }
            } label: {
                ZStack {
                    Circle()
                        .stroke(t.insetSurface, lineWidth: 6)
                        .frame(width: 196, height: 196)

                    Circle()
                        .trim(from: 0, to: displayProgress)
                        .stroke(t.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 196, height: 196)
                        .animation(QuranLiquidSpring.morph, value: displayProgress)

                    VStack(spacing: 4) {
                        Text("\(store.tasbihCount)")
                            .font(.system(size: 44, weight: .semibold).monospacedDigit())
                            .tracking(-1.0)
                            .foregroundStyle(t.primaryInk)
                            .contentTransition(.numericText())

                        Text(isEN ? "Tap anywhere · Round \(rounds + 1)" : "Ketuk lingkaran · Putaran \(rounds + 1)")
                            .font(.system(size: 11.5, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }
                }
                .frame(width: 214, height: 214)
                .contentShape(Circle())
            }
            .quranLiquidPress(intensity: 0.85)
            .padding(.vertical, 6)
        }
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
                subtitle: "\(readCount) / 604 \(L.pagesFull(lang)) · \(store.khatamPercentText)",
                onClose: { dismiss() }
            )
        } content: {
            VStack(alignment: .leading, spacing: 14) {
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

// MARK: - 4. Dedicated Ramadan & Fasting Companion Sheet (Imsak/Iftar + 30-Day Fasting/Tarawih + 30-Juz Khatam + Authentic Du'as)

struct RamadanCompanionSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var ramadanTabNamespace

    private enum RamadanSection: String, CaseIterable, Identifiable {
        case tracker
        case juz30
        case duas
        var id: String { rawValue }
    }

    @State private var section: RamadanSection = .tracker

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: isEN ? "Ramadan Companion" : "Pendamping Ramadhan",
                subtitle: store.isHijriRamadan()
                    ? "\(L.ramadanTitle(lang)) \(store.hijriDayNumber()) · \(store.hijriDateString())"
                    : store.hijriDateString(),
                onClose: { dismiss() }
            )
        } content: {
            TimelineView(.periodic(from: .now, by: 1.0)) { context in
                let snap = QuranPrayerCalculator.snapshot(now: context.date, presetID: store.prayerCityPresetID)

                VStack(alignment: .leading, spacing: 14) {
                    // Live Sahur (Imsak / Fajr) & Iftar (Maghrib) Schedule Card
                    VStack(spacing: 12) {
                        HStack(spacing: 0) {
                            fastingTimeColumn(
                                label: "Imsak",
                                time: snap.formattedTime(snap.imsakTime),
                                highlight: false,
                                tokens: t
                            )
                            Divider().frame(height: 28).overlay(t.hairline)
                            fastingTimeColumn(
                                label: PrayerKind.fajr.title(for: lang),
                                time: snap.formattedTime(snap.fajrTime),
                                highlight: false,
                                tokens: t
                            )
                            Divider().frame(height: 28).overlay(t.hairline)
                            fastingTimeColumn(
                                label: isEN ? "Iftar · Maghrib" : "Buka · Maghrib",
                                time: snap.formattedTime(snap.maghribTime),
                                highlight: true,
                                tokens: t
                            )
                        }

                        if let dayProg = snap.fastingDayProgress(at: context.date) {
                            let secsToIftar = max(0, Int(snap.maghribTime.timeIntervalSince(context.date)))
                            let hrs = secsToIftar / 3600
                            let mins = (secsToIftar % 3600) / 60

                            VStack(spacing: 6) {
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(t.insetSurface)
                                        Capsule()
                                            .fill(LinearGradient(colors: [t.accent, t.softGold], startPoint: .leading, endPoint: .trailing))
                                            .frame(width: max(8, geo.size.width * dayProg))
                                    }
                                }
                                .frame(height: 4.5)

                                HStack {
                                    Text(isEN ? "Daytime Fast" : "Waktu Puasa")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(t.secondaryInk)
                                    Spacer()
                                    Text(
                                        hrs > 0
                                            ? (isEN ? "Iftar in \(hrs)h \(mins)m" : "Buka \(hrs)j \(mins)m lagi")
                                            : (isEN ? "Iftar in \(mins)m" : "Buka \(mins)m lagi")
                                    )
                                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(t.accent)
                                }
                            }
                        }
                    }
                    .padding(15)
                    .quranEditorialSurface(cornerRadius: 18)

                    // Segmented Switcher: 30-Day Tracker · 30 Juz Khatam · Authentic Du'as
                    QuranSegmentedPillTrack {
                        ForEach(RamadanSection.allCases) { item in
                            let selected = (section == item)
                            let label: String = {
                                switch item {
                                case .tracker: return isEN ? "30-Day Log" : "30 Hari"
                                case .juz30: return "30 Juz"
                                case .duas: return isEN ? "Du'as" : "Doa"
                                }
                            }()
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) { section = item }
                            } label: {
                                Text(label)
                                    .font(.system(size: 12, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 32)
                                    .modifier(ActiveGlassPillModifier(isActive: selected, id: "ramadanSecPill", namespace: ramadanTabNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    switch section {
                    case .tracker:
                        ramadanThirtyDayGrid(tokens: t, isEN: isEN)
                    case .juz30:
                        ramadanJuzGrid(tokens: t, lang: lang, isEN: isEN)
                    case .duas:
                        ramadanDuasSection(tokens: t, isEN: isEN)
                    }

                    // Optional Home Pin Toggle (So users can keep Ramadan card on Home for Sunnah fasting / prep anytime!)
                    if !store.isHijriRamadan() {
                        QuranToggleRow(
                            title: isEN ? "Pin Ramadan Card on Home" : "Tampilkan Kartu Ramadhan di Beranda",
                            subtitle: isEN ? "Auto-shows during Hijri Ramadan" : "Otomatis muncul saat bulan Ramadhan",
                            isOn: $store.showRamadanOnHome
                        )
                        .padding(14)
                        .quranEditorialSurface(cornerRadius: 16)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 18)
            }
        }
    }

    private func fastingTimeColumn(label: String, time: String, highlight: Bool, tokens t: QuranThemeTokens) -> some View {
        VStack(spacing: 3) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)
            Text(time)
                .font(.system(size: 16, weight: .semibold).monospacedDigit())
                .foregroundStyle(highlight ? t.accent : t.primaryInk)
        }
        .frame(maxWidth: .infinity)
    }

    private func ramadanThirtyDayGrid(tokens t: QuranThemeTokens, isEN: Bool) -> some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 7), count: 6)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(isEN ? "Tap day: Fasted (\(store.ramadanFastedDays.count)/30)" : "Ketuk hari: Puasa (\(store.ramadanFastedDays.count)/30)")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                Spacer()
                Text(isEN ? "Hold: Tarawih (\(store.ramadanTarawihDays.count))" : "Tahan: Tarawih (\(store.ramadanTarawihDays.count))")
                    .font(.system(size: 11.5).monospacedDigit())
                    .foregroundStyle(t.secondaryInk)
            }

            LazyVGrid(columns: cols, spacing: 7) {
                ForEach(1...30, id: \.self) { day in
                    let fasted = store.ramadanFastedDays.contains(day)
                    let tarawih = store.ramadanTarawihDays.contains(day)
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            if fasted {
                                store.ramadanFastedDays.remove(day)
                            } else {
                                store.ramadanFastedDays.insert(day)
                            }
                        }
                    } label: {
                        ZStack(alignment: .bottom) {
                            Text("\(day)")
                                .font(.system(size: 13, weight: fasted ? .bold : .medium).monospacedDigit())
                                .foregroundStyle(fasted ? t.primaryButtonLabel : t.primaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 38)
                                .background(
                                    fasted ? t.accent : t.insetSurface,
                                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                                )

                            if tarawih {
                                Circle()
                                    .fill(fasted ? t.primaryButtonLabel : t.softGold)
                                    .frame(width: 4.5, height: 4.5)
                                    .padding(.bottom, 4)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button {
                            if fasted { store.ramadanFastedDays.remove(day) } else { store.ramadanFastedDays.insert(day) }
                        } label: {
                            Label(isEN ? "Toggle Fasted" : "Tandai Puasa", systemImage: "checkmark.circle")
                        }
                        Button {
                            if tarawih { store.ramadanTarawihDays.remove(day) } else { store.ramadanTarawihDays.insert(day) }
                        } label: {
                            Label(isEN ? "Toggle Tarawih" : "Tandai Tarawih", systemImage: "moon.stars")
                        }
                    }
                }
            }
        }
        .padding(14)
        .quranEditorialSurface(cornerRadius: 18)
    }

    private func ramadanJuzGrid(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let cols = Array(repeating: GridItem(.flexible(), spacing: 7), count: 6)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(isEN ? "Completed \(store.ramadanCompletedJuz.count) / 30 Juz" : "Selesai \(store.ramadanCompletedJuz.count) / 30 Juz")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
                Spacer()
                Text(isEN ? "Tap to mark · Hold to open" : "Ketuk tandai · Tahan buka")
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk)
            }

            LazyVGrid(columns: cols, spacing: 7) {
                ForEach(1...30, id: \.self) { juz in
                    let done = store.ramadanCompletedJuz.contains(juz)
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            if done { store.ramadanCompletedJuz.remove(juz) } else { store.ramadanCompletedJuz.insert(juz) }
                        }
                    } label: {
                        Text("\(juz)")
                            .font(.system(size: 13, weight: done ? .bold : .medium).monospacedDigit())
                            .foregroundStyle(done ? t.primaryButtonLabel : t.primaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .background(done ? t.accent : t.insetSurface, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                                if let info = repository.juzSummaries.first(where: { $0.juz == juz }) {
                                    store.openSurah(info.startSurahNumber, ayah: info.startAyahNumber, page: info.startPage)
                                }
                            }
                        } label: {
                            Label(isEN ? "Open Juz \(juz)" : "Buka Juz \(juz)", systemImage: "book")
                        }
                        Button {
                            if done { store.ramadanCompletedJuz.remove(juz) } else { store.ramadanCompletedJuz.insert(juz) }
                        } label: {
                            Label(done ? (isEN ? "Mark Unread" : "Belum Selesai") : (isEN ? "Mark Completed" : "Tandai Selesai"), systemImage: "checkmark")
                        }
                    }
                }
            }
        }
        .padding(14)
        .quranEditorialSurface(cornerRadius: 18)
    }

    private func ramadanDuasSection(tokens t: QuranThemeTokens, isEN: Bool) -> some View {
        VStack(spacing: 10) {
            ForEach(QuranDailyMuslimLibrary.ramadanDuas) { item in
                VStack(alignment: .leading, spacing: 9) {
                    Text(isEN ? item.titleEN : item.titleID)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(t.primaryInk)

                    QuranArabicText(
                        text: item.arabic,
                        font: store.arabicFontChoice.swiftUIFont(size: max(23, store.arabicFontSize - 4)),
                        color: t.primaryInk,
                        lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 8)
                    )

                    Text(isEN ? item.translationEN : item.translationID)
                        .font(.system(size: 12.5))
                        .foregroundStyle(t.secondaryInk)
                        .lineSpacing(3.2)

                    Text(isEN ? item.sourceEN : item.sourceID)
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk.opacity(0.72))
                }
                .padding(15)
                .quranEditorialSurface(cornerRadius: 18)
            }
        }
    }
}
