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

// MARK: - 2. Serene Editorial Adhkar, Verbatim Qur'anic Du'as & Haptic Tasbih Reader

struct MuslimAdhkarSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    @State private var category: AdhkarCategory = .morning
    @State private var showTasbihMode: Bool = false
    @State private var fontBoost: Double = 0
    @State private var didSeedInitialCategory: Bool = false

    private func categoryIcon(_ cat: AdhkarCategory) -> String {
        switch cat {
        case .morning: return "sun.horizon"
        case .evening: return "sunset"
        case .afterPrayer: return "checkmark.seal"
        case .quranicDua: return "book.closed"
        }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: showTasbihMode ? L.tasbihTitle(lang) : (isEN ? "Adhkar & Du'a" : "Dzikir & Doa"),
                onClose: { dismiss() }
            ) {
                HStack(spacing: 6) {
                    if !showTasbihMode {
                        Button {
                            QuranHaptics.light()
                            withAnimation(QuranLiquidSpring.morph) {
                                fontBoost = (fontBoost >= 4) ? -2 : (fontBoost + 2)
                            }
                        } label: {
                            Text("Aa")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(fontBoost == 0 ? t.secondaryInk : t.accent)
                                .frame(width: 32, height: 30)
                                .background(t.insetSurface, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.sheetMorph) {
                            showTasbihMode.toggle()
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: showTasbihMode ? "text.book.closed" : "circle.dotted")
                                .font(.system(size: 12, weight: .semibold))
                            Text(showTasbihMode ? (isEN ? "Adhkar" : "Dzikir") : L.tasbihTitle(lang))
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 11)
                        .frame(height: 30)
                        .background(t.accent.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        } content: {
            VStack(alignment: .leading, spacing: 16) {
                if showTasbihMode {
                    tasbihCounterBody(tokens: t, lang: lang, isEN: isEN)
                } else {
                    // 1. Comfortable Scrollable Category Pills (Never Cramped!)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(AdhkarCategory.allCases) { item in
                                let selected = (category == item)
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        category = item
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: categoryIcon(item))
                                            .font(.system(size: 12, weight: .semibold))
                                        Text(item.title(for: lang))
                                            .font(.system(size: 13, weight: selected ? .semibold : .medium))
                                    }
                                    .foregroundStyle(selected ? t.primaryButtonLabel : t.primaryInk)
                                    .padding(.horizontal, 14)
                                    .frame(height: 36)
                                    .background(selected ? t.accent : t.insetSurface, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 2)
                    }

                    if category == .quranicDua {
                        quranicDuaList(tokens: t, lang: lang, isEN: isEN)
                    } else {
                        adhkarCategoryList(tokens: t, lang: lang, isEN: isEN)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 20)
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
        let doneTotal = items.filter { (store.adhkarCountsToday[$0.id] ?? 0) >= $0.targetCount }.count
        let anyCounted = items.contains { (store.adhkarCountsToday[$0.id] ?? 0) > 0 }
        let frac = items.isEmpty ? 0.0 : Double(doneTotal) / Double(items.count)
        let arabSize = max(25, min(38, store.arabicFontSize - 1 + fontBoost))
        let transSize = max(14.5, min(19.0, store.translationFontSize + 0.5 + fontBoost * 0.5))

        return VStack(alignment: .leading, spacing: 14) {
            // Subtle Session Progress Header
            VStack(spacing: 7) {
                HStack {
                    Text(
                        isEN
                            ? "\(doneTotal) of \(items.count) completed"
                            : "\(doneTotal) dari \(items.count) selesai"
                    )
                    .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(doneTotal == items.count && !items.isEmpty ? t.accent : t.secondaryInk)

                    Spacer()

                    if anyCounted {
                        Button {
                            QuranHaptics.light()
                            withAnimation(QuranLiquidSpring.morph) {
                                for entry in items {
                                    store.adhkarCountsToday[entry.id] = 0
                                }
                            }
                        } label: {
                            Text(L.resetLabel(lang))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.accent)
                        }
                        .buttonStyle(.plain)
                    }
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(t.insetSurface)
                        Capsule()
                            .fill(t.accent)
                            .frame(width: max(doneTotal > 0 ? 10 : 0, geo.size.width * frac))
                            .animation(QuranLiquidSpring.morph, value: frac)
                    }
                }
                .frame(height: 4)
            }
            .padding(.horizontal, 2)

            // Spacious Editorial Dhikr Cards
            ForEach(Array(items.enumerated()), id: \.element.id) { idx, entry in
                let count = store.adhkarCountsToday[entry.id] ?? 0
                let clampedCount = min(count, entry.targetCount)
                let isDone = (count >= entry.targetCount)
                let itemFrac = Double(clampedCount) / Double(max(1, entry.targetCount))

                VStack(alignment: .leading, spacing: 14) {
                    // Card Header: Number + Title + Optional Verse Reference
                    HStack(alignment: .center, spacing: 10) {
                        Text(String(format: "%02d", idx + 1))
                            .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                            .foregroundStyle(isDone ? t.primaryButtonLabel : t.accent)
                            .frame(width: 28, height: 28)
                            .background(isDone ? t.accent : t.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                        Text(entry.title(for: lang))
                            .font(.system(size: 15.5, weight: .semibold))
                            .tracking(-0.2)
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
                                HStack(spacing: 3) {
                                    Text("QS. \(sNum):\(aNum)")
                                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                    Image(systemName: "arrow.up.right")
                                        .font(.system(size: 9, weight: .bold))
                                }
                                .foregroundStyle(t.secondaryInk)
                                .padding(.horizontal, 9)
                                .frame(height: 25)
                                .background(t.insetSurface, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Calm Inset Arabic Reading Well (Honors Arabic Toggle Too!)
                    if store.showArabic {
                        VStack(alignment: .trailing, spacing: 0) {
                            QuranArabicText(
                                text: entry.arabic,
                                font: store.arabicFontChoice.swiftUIFont(size: arabSize),
                                color: t.primaryInk,
                                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 12)
                            )
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity)
                        .background(
                            t.insetSurface.opacity(0.55),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                    }

                    // High-Clarity Readable Translation
                    Text(entry.translation(for: lang))
                        .font(.system(size: transSize, weight: .regular))
                        .foregroundStyle(t.primaryInk.opacity(0.86))
                        .lineSpacing(5.2)
                        .fixedSize(horizontal: false, vertical: true)

                    // Classical Hadith / Qur'anic Attribution
                    HStack(spacing: 5) {
                        Image(systemName: "books.vertical")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(t.softGold)
                        Text(entry.source(for: lang))
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                    }

                    // Full-Width Ergonomic Thumb Counter Bar at Bottom of Card
                    Button {
                        withAnimation(QuranLiquidSpring.morph) {
                            store.incrementAdhkar(id: entry.id, target: entry.targetCount)
                        }
                    } label: {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .fill(isDone ? t.accent : t.insetSurface)

                                if !isDone && clampedCount > 0 {
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .fill(t.accent.opacity(0.18))
                                        .frame(width: geo.size.width * itemFrac)
                                }

                                HStack {
                                    HStack(spacing: 6) {
                                        Image(systemName: isDone ? "checkmark.circle.fill" : "hand.tap")
                                            .font(.system(size: 13, weight: .semibold))
                                        Text(
                                            isDone
                                                ? (isEN ? "Completed" : "Selesai Dibaca")
                                                : (entry.targetCount == 1
                                                    ? (isEN ? "Mark as Read" : "Tandai Selesai")
                                                    : (isEN ? "Tap to Count" : "Ketuk Hitung Dzikir"))
                                        )
                                        .font(.system(size: 13, weight: .semibold))
                                    }

                                    Spacer()

                                    Text("\(clampedCount) / \(entry.targetCount)×")
                                        .font(.system(size: 13, weight: .bold).monospacedDigit())
                                        .contentTransition(.numericText())
                                }
                                .foregroundStyle(isDone ? t.primaryButtonLabel : t.accent)
                                .padding(.horizontal, 14)
                            }
                        }
                        .frame(height: 42)
                    }
                    .buttonStyle(.plain)
                }
                .padding(18)
                .quranEditorialSurface(cornerRadius: 22)
            }
        }
    }

    private func quranicDuaList(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let arabSize = max(25, min(38, store.arabicFontSize - 1 + fontBoost))
        let transSize = max(14.5, min(19.0, store.translationFontSize + 0.5 + fontBoost * 0.5))

        return VStack(spacing: 14) {
            ForEach(Array(QuranDailyMuslimLibrary.quranicDuas.enumerated()), id: \.element.id) { idx, ref in
                if let s = repository.surah(ref.surah),
                   let a = repository.ayah(surah: ref.surah, ayah: ref.ayah) {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .center, spacing: 10) {
                            Text(String(format: "%02d", idx + 1))
                                .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                                .foregroundStyle(t.accent)
                                .frame(width: 28, height: 28)
                                .background(t.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(ref.label(for: lang))
                                    .font(.system(size: 15.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                Text("QS. \(s.name) · \(s.number):\(a.number)")
                                    .font(.system(size: 12, weight: .medium).monospacedDigit())
                                    .foregroundStyle(t.accent)
                            }

                            Spacer()
                        }

                        if store.showArabic {
                            QuranArabicText(
                                text: a.arabic,
                                font: store.arabicFontChoice.swiftUIFont(size: arabSize),
                                color: t.primaryInk,
                                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 12)
                            )
                            .padding(16)
                            .frame(maxWidth: .infinity)
                            .background(
                                t.insetSurface.opacity(0.55),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                        }

                        Text(a.translation(for: lang))
                            .font(.system(size: transSize, weight: .regular))
                            .foregroundStyle(t.primaryInk.opacity(0.86))
                            .lineSpacing(5.2)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 8) {
                            Button {
                                QuranHaptics.light()
                                dismiss()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
                                    store.openSurah(s.number, ayah: a.number, page: a.page)
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "book")
                                        .font(.system(size: 12, weight: .semibold))
                                    Text(isEN ? "Open in Surah" : "Buka di Surah")
                                        .font(.system(size: 12.5, weight: .semibold))
                                }
                                .foregroundStyle(t.accent)
                                .frame(maxWidth: .infinity)
                                .frame(height: 38)
                                .background(t.accent.opacity(0.11), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)

                            Button {
                                QuranHaptics.selection()
                                dismiss()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                                    store.startNoteWithQuote(surah: s, ayah: a)
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "pencil.line")
                                        .font(.system(size: 12, weight: .semibold))
                                    Text(L.quoteVerseLabel(lang))
                                        .font(.system(size: 12.5, weight: .semibold))
                                }
                                .foregroundStyle(t.primaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 38)
                                .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(18)
                    .quranEditorialSurface(cornerRadius: 22)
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

// MARK: - 4. Year-Round Fasting Companion & Ramadan-Only Mode Sheet
// Outside Ramadan: Dedicated to Sunnah Fasting (Monday-Thursday, Ayyamul Bidh, Arafah, Ashura) & Qadha Log!
// During Hijri Month 9 (Ramadan): Automatically unlocks 30-Day Ramadan Tracker, Tarawih & 30-Juz Khatam!

struct FastingAndRamadanSheet: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss
    @Namespace private var fastingTabNamespace

    private enum FastingTab: String, CaseIterable, Identifiable {
        case main
        case secondary
        case duas
        var id: String { rawValue }
    }

    @State private var tab: FastingTab = .main

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let inRamadan = store.isHijriRamadan()

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: inRamadan ? (isEN ? "Ramadan" : "Ramadhan") : (isEN ? "Fasting" : "Puasa"),
                onClose: { dismiss() }
            )
        } content: {
            TimelineView(.periodic(from: .now, by: 1.0)) { context in
                let now = context.date
                let snap = QuranPrayerCalculator.snapshot(now: now, presetID: store.prayerCityPresetID)

                VStack(alignment: .leading, spacing: 15) {
                    // Live Sahur (Imsak / Fajr) & Iftar (Maghrib) Card
                    VStack(spacing: 11) {
                        HStack(spacing: 0) {
                            fastingTimeColumn(label: "Imsak", time: snap.formattedTime(snap.imsakTime), highlight: false, tokens: t)
                            Divider().frame(height: 28).overlay(t.hairline)
                            fastingTimeColumn(label: PrayerKind.fajr.title(for: lang), time: snap.formattedTime(snap.fajrTime), highlight: false, tokens: t)
                            Divider().frame(height: 28).overlay(t.hairline)
                            fastingTimeColumn(label: isEN ? "Iftar · Maghrib" : "Buka · Maghrib", time: snap.formattedTime(snap.maghribTime), highlight: true, tokens: t)
                        }

                        if let dayProg = snap.fastingDayProgress(at: now) {
                            let secsToIftar = max(0, Int(snap.maghribTime.timeIntervalSince(now)))
                            let hrs = secsToIftar / 3600
                            let mins = (secsToIftar % 3600) / 60

                            VStack(spacing: 5) {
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
                    .padding(14)
                    .quranEditorialSurface(cornerRadius: 18)

                    // Context-Adaptive Segmented Tabs (Year-Round Sunnah/Qadha vs Ramadan 30-Day/30-Juz)
                    QuranSegmentedPillTrack {
                        ForEach(FastingTab.allCases) { item in
                            let selected = (tab == item)
                            let label: String = {
                                if inRamadan {
                                    switch item {
                                    case .main: return isEN ? "30-Day Log" : "30 Hari"
                                    case .secondary: return "30 Juz"
                                    case .duas: return isEN ? "Du'as" : "Doa"
                                    }
                                } else {
                                    switch item {
                                    case .main: return "Sunnah"
                                    case .secondary: return isEN ? "Qadha & Log" : "Qadha"
                                    case .duas: return isEN ? "Du'as" : "Doa"
                                    }
                                }
                            }()
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) { tab = item }
                            } label: {
                                Text(label)
                                    .font(.system(size: 12, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 32)
                                    .modifier(ActiveGlassPillModifier(isActive: selected, id: "fastingTabPill", namespace: fastingTabNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if inRamadan {
                        switch tab {
                        case .main:
                            ramadanThirtyDayGrid(tokens: t, isEN: isEN)
                        case .secondary:
                            ramadanJuzGrid(tokens: t, lang: lang, isEN: isEN)
                        case .duas:
                            ramadanDuasSection(tokens: t, inRamadan: true, isEN: isEN)
                        }
                    } else {
                        switch tab {
                        case .main:
                            yearRoundSunnahSection(now: now, tokens: t, isEN: isEN)
                        case .secondary:
                            qadhaTrackerSection(tokens: t, isEN: isEN)
                        case .duas:
                            ramadanDuasSection(tokens: t, inRamadan: false, isEN: isEN)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 2)
                .padding(.bottom, 18)
            }
        }
    }

    // MARK: - Year-Round Sunnah Fasting, Interactive 7-Day Week Log & Upcoming Schedule

    private func yearRoundSunnahSection(now: Date, tokens t: QuranThemeTokens, isEN: Bool) -> some View {
        let todayCtx = store.islamicDayContext(for: now)
        let fastedToday = store.isDateFasted(now)
        let forbiddenToday = (todayCtx?.isFastingForbidden == true)
        let upcoming = upcomingSunnahDates(from: now, limit: 5)
        let monthPrefix: String = {
            let f = DateFormatter()
            f.dateFormat = "yyyy-MM"
            return f.string(from: now)
        }()
        let monthCount = store.fastedDateKeys.filter { $0.hasPrefix(monthPrefix) }.count
        let qadhaRemaining = max(0, store.qadhaTargetDays - store.qadhaCompletedDays)
        let weekDays = currentWeekDates(around: now)

        return VStack(alignment: .leading, spacing: 12) {
            // 1. Clean 3-Metric Fasting Overview Strip
            HStack(spacing: 8) {
                fastingStatTile(
                    value: "\(monthCount)",
                    label: isEN ? "This Month" : "Bulan Ini",
                    tint: t.accent,
                    tokens: t
                )
                fastingStatTile(
                    value: "\(store.fastedDateKeys.count)",
                    label: isEN ? "Total Logged" : "Total Puasa",
                    tint: t.primaryInk,
                    tokens: t
                )
                fastingStatTile(
                    value: "\(qadhaRemaining)",
                    label: isEN ? "Qadha Left" : "Sisa Qadha",
                    tint: qadhaRemaining > 0 ? t.softGold : t.accent,
                    tokens: t
                )
            }

            // 2. Interactive 7-Day Week Fasting Log Card
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(todayCtx?.label ?? (isEN ? "Today's Fast" : "Puasa Hari Ini"))
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(forbiddenToday ? Color.orange : t.primaryInk)
                        Text(
                            forbiddenToday
                                ? (isEN ? "Fasting prohibited on Eid / Tashriq" : "Diharamkan puasa di hari raya / tasyrik")
                                : (fastedToday
                                    ? (isEN ? "Logged as fasting today" : "Tercatat berpuasa hari ini")
                                    : (isEN ? "Tap today or any day this week to log" : "Ketuk hari ini atau hari di minggu ini untuk catat"))
                        )
                        .font(.system(size: 11.5))
                        .foregroundStyle(t.secondaryInk)
                    }

                    Spacer(minLength: 6)

                    if !forbiddenToday {
                        Button {
                            withAnimation(QuranLiquidSpring.morph) {
                                store.toggleFastLogged(for: now)
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: fastedToday ? "checkmark.circle.fill" : "plus.circle.fill")
                                    .font(.system(size: 13, weight: .semibold))
                                Text(fastedToday ? (isEN ? "Fasting" : "Puasa") : (isEN ? "Log Today" : "Catat"))
                                    .font(.system(size: 12.5, weight: .semibold))
                            }
                            .foregroundStyle(fastedToday ? t.primaryButtonLabel : t.accent)
                            .padding(.horizontal, 13)
                            .frame(height: 34)
                            .background(fastedToday ? t.accent : t.accent.opacity(0.13), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider().overlay(t.hairline)

                HStack(spacing: 6) {
                    ForEach(weekDays, id: \.self) { day in
                        let cal = Calendar.current
                        let isToday = cal.isDate(day, inSameDayAs: now)
                        let logged = store.isDateFasted(day)
                        let ctx = store.islamicDayContext(for: day)
                        let isSunnah = (ctx?.isSunnahFast == true && ctx?.isFastingForbidden != true)
                        let isForbidden = (ctx?.isFastingForbidden == true)

                        Button {
                            guard !isForbidden else { return }
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                store.toggleFastLogged(for: day)
                            }
                        } label: {
                            VStack(spacing: 5) {
                                Text(shortWeekdaySymbol(for: day, isEN: isEN))
                                    .font(.system(size: 10, weight: isToday ? .bold : .semibold))
                                    .foregroundStyle(isToday ? t.accent : t.secondaryInk)

                                ZStack {
                                    Circle()
                                        .fill(logged ? t.accent : (isToday ? t.accent.opacity(0.13) : t.insetSurface))
                                        .frame(width: 33, height: 33)
                                        .overlay(
                                            Circle()
                                                .strokeBorder(
                                                    isToday && !logged ? t.accent : Color.clear,
                                                    lineWidth: 1.2
                                                )
                                        )

                                    if logged {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 11.5, weight: .bold))
                                            .foregroundStyle(t.primaryButtonLabel)
                                    } else {
                                        Text("\(cal.component(.day, from: day))")
                                            .font(.system(size: 12, weight: isToday ? .bold : .medium).monospacedDigit())
                                            .foregroundStyle(isForbidden ? t.secondaryInk.opacity(0.4) : t.primaryInk)
                                    }
                                }

                                Circle()
                                    .fill(isSunnah ? t.softGold : Color.clear)
                                    .frame(width: 4.5, height: 4.5)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.plain)
                        .disabled(isForbidden)
                    }
                }
            }
            .padding(14)
            .quranEditorialSurface(cornerRadius: 18)

            // 3. Upcoming Sunnah Fasting Opportunities
            VStack(alignment: .leading, spacing: 8) {
                Text(isEN ? "Upcoming Sunnah Fasts" : "Jadwal Puasa Sunnah Terdekat")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(t.secondaryInk)
                    .padding(.leading, 2)

                VStack(spacing: 0) {
                    ForEach(Array(upcoming.enumerated()), id: \.offset) { idx, item in
                        let isLogged = store.isDateFasted(item.date)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                store.toggleFastLogged(for: item.date)
                            }
                        } label: {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.reason)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(t.primaryInk)
                                    Text("\(item.gregorianLabel) · \(store.hijriDateString(date: item.date))")
                                        .font(.system(size: 11).monospacedDigit())
                                        .foregroundStyle(t.secondaryInk)
                                }

                                Spacer()

                                Image(systemName: isLogged ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 18, weight: .medium))
                                    .foregroundStyle(isLogged ? t.accent : t.secondaryInk.opacity(0.45))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11.5)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if idx < upcoming.count - 1 {
                            Divider().overlay(t.hairline).padding(.horizontal, 14)
                        }
                    }
                }
                .quranEditorialSurface(cornerRadius: 16)
            }
        }
    }

    private func fastingStatTile(value: String, label: String, tint: Color, tokens t: QuranThemeTokens) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 18, weight: .bold).monospacedDigit())
                .foregroundStyle(tint)
                .contentTransition(.numericText())
            Text(label)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .quranEditorialSurface(cornerRadius: 14)
    }

    private func currentWeekDates(around anchor: Date) -> [Date] {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 2 // Monday-first week strip
        let startOfAnchor = cal.startOfDay(for: anchor)
        let weekday = cal.component(.weekday, from: startOfAnchor)
        let diffToMon = (weekday + 5) % 7
        let monday = cal.date(byAdding: .day, value: -diffToMon, to: startOfAnchor) ?? startOfAnchor
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: monday) }
    }

    private func shortWeekdaySymbol(for date: Date, isEN: Bool) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: isEN ? "en_US" : "id_ID")
        f.dateFormat = "EEEEE"
        return f.string(from: date).uppercased()
    }

    private func upcomingSunnahDates(from start: Date, limit: Int) -> [(date: Date, gregorianLabel: String, reason: String)] {
        let cal = Calendar.current
        let f = DateFormatter()
        f.locale = Locale(identifier: store.language == .english ? "en_US" : "id_ID")
        f.dateFormat = "EEE, d MMM"

        var found: [(Date, String, String)] = []
        for offset in 1...28 {
            guard let d = cal.date(byAdding: .day, value: offset, to: start) else { continue }
            if let ctx = store.islamicDayContext(for: d), ctx.isSunnahFast && !ctx.isFastingForbidden {
                found.append((d, f.string(from: d), ctx.label))
                if found.count >= limit { break }
            }
        }
        return found
    }

    private func qadhaTrackerSection(tokens t: QuranThemeTokens, isEN: Bool) -> some View {
        let target = store.qadhaTargetDays
        let done = min(max(0, store.qadhaCompletedDays), max(target, store.qadhaCompletedDays))
        let remaining = max(0, target - done)
        let frac = target > 0 ? min(1.0, Double(done) / Double(target)) : 0.0
        let loggedHistory = recentLoggedFastDates(limit: 8)

        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 13) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(isEN ? "Qadha Fasting Tracker" : "Catatan Hutang Puasa (Qadha)")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text(
                            target == 0
                                ? (isEN ? "Set target days if you have Qadha fasts" : "Atur jumlah hari bila memiliki qadha puasa")
                                : (remaining == 0
                                    ? (isEN ? "All Qadha fasts completed" : "Alhamdulillah seluruh qadha selesai")
                                    : (isEN ? "\(remaining) days remaining" : "Sisa \(remaining) hari lagi"))
                        )
                        .font(.system(size: 11.5))
                        .foregroundStyle(t.secondaryInk)
                    }
                    Spacer()
                    Text("\(done)/\(target)")
                        .font(.system(size: 18, weight: .bold).monospacedDigit())
                        .foregroundStyle(t.accent)
                        .contentTransition(.numericText())
                }

                if target > 0 {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(t.insetSurface)
                            Capsule()
                                .fill(t.accent)
                                .frame(width: max(done > 0 ? 8 : 0, geo.size.width * frac))
                                .animation(QuranLiquidSpring.morph, value: frac)
                        }
                    }
                    .frame(height: 5)
                }

                Divider().overlay(t.hairline)

                liquidCounterRow(
                    title: isEN ? "Total Qadha Target" : "Target Qadha",
                    value: store.qadhaTargetDays,
                    tokens: t,
                    onDec: {
                        guard store.qadhaTargetDays > 0 else { return }
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.qadhaTargetDays -= 1
                            if store.qadhaCompletedDays > store.qadhaTargetDays {
                                store.qadhaCompletedDays = store.qadhaTargetDays
                            }
                        }
                    },
                    onInc: {
                        guard store.qadhaTargetDays < 60 else { return }
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.qadhaTargetDays += 1
                        }
                    }
                )

                liquidCounterRow(
                    title: isEN ? "Completed Qadha" : "Qadha Selesai",
                    value: store.qadhaCompletedDays,
                    tokens: t,
                    onDec: {
                        guard store.qadhaCompletedDays > 0 else { return }
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.qadhaCompletedDays -= 1
                        }
                    },
                    onInc: {
                        guard store.qadhaCompletedDays < max(60, store.qadhaTargetDays) else { return }
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.qadhaCompletedDays += 1
                            if store.qadhaTargetDays < store.qadhaCompletedDays {
                                store.qadhaTargetDays = store.qadhaCompletedDays
                            }
                        }
                    }
                )
            }
            .padding(15)
            .quranEditorialSurface(cornerRadius: 18)

            if !loggedHistory.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(isEN ? "Logged Fasting History" : "Riwayat Hari Puasa")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                        Spacer()
                        Text("\(store.fastedDateKeys.count) \(isEN ? "days" : "hari")")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                    }
                    .padding(.horizontal, 2)

                    VStack(spacing: 0) {
                        ForEach(Array(loggedHistory.enumerated()), id: \.element.key) { idx, entry in
                            HStack(spacing: 10) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(t.accent)

                                VStack(alignment: .leading, spacing: 1.5) {
                                    Text(entry.gregorianText)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(t.primaryInk)
                                    Text(entry.hijriText)
                                        .font(.system(size: 11))
                                        .foregroundStyle(t.secondaryInk)
                                }

                                Spacer()

                                Button {
                                    QuranHaptics.light()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.toggleFastLogged(for: entry.date)
                                    }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(t.secondaryInk)
                                        .frame(width: 26, height: 26)
                                        .background(t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10.5)

                            if idx < loggedHistory.count - 1 {
                                Divider().overlay(t.hairline).padding(.horizontal, 14)
                            }
                        }
                    }
                    .quranEditorialSurface(cornerRadius: 16)
                }
            }
        }
    }

    private func liquidCounterRow(
        title: String,
        value: Int,
        tokens t: QuranThemeTokens,
        onDec: @escaping () -> Void,
        onInc: @escaping () -> Void
    ) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 13.5, weight: .medium))
                .foregroundStyle(t.primaryInk)
            Spacer()
            HStack(spacing: 8) {
                Button(action: onDec) {
                    Image(systemName: "minus")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 32, height: 32)
                        .contentShape(Circle())
                        .quranGlassOrb(interactive: true)
                }
                .buttonStyle(.plain)

                Text("\(value)")
                    .font(.system(size: 14.5, weight: .bold).monospacedDigit())
                    .foregroundStyle(t.accent)
                    .frame(minWidth: 28)
                    .contentTransition(.numericText())

                Button(action: onInc) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(t.primaryInk)
                        .frame(width: 32, height: 32)
                        .contentShape(Circle())
                        .quranGlassOrb(interactive: true)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func recentLoggedFastDates(limit: Int) -> [(key: String, date: Date, gregorianText: String, hijriText: String)] {
        let parser = DateFormatter()
        parser.dateFormat = "yyyy-MM-dd"
        let display = DateFormatter()
        display.locale = Locale(identifier: store.language == .english ? "en_US" : "id_ID")
        display.dateFormat = "EEEE, d MMM yyyy"

        return store.fastedDateKeys
            .sorted(by: >)
            .prefix(limit)
            .compactMap { key in
                guard let d = parser.date(from: key) else { return nil }
                return (key, d, display.string(from: d), store.hijriDateString(date: d))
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
                Text(isEN ? "Fasted (\(store.ramadanFastedDays.count)/30)" : "Puasa (\(store.ramadanFastedDays.count)/30)")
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
                            if fasted { store.ramadanFastedDays.remove(day) } else { store.ramadanFastedDays.insert(day) }
                        }
                    } label: {
                        ZStack(alignment: .bottom) {
                            Text("\(day)")
                                .font(.system(size: 13, weight: fasted ? .bold : .medium).monospacedDigit())
                                .foregroundStyle(fasted ? t.primaryButtonLabel : t.primaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 38)
                                .background(fasted ? t.accent : t.insetSurface, in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                            if tarawih {
                                Circle()
                                    .fill(fasted ? t.primaryButtonLabel : t.softGold)
                                    .frame(width: 4.5, height: 4.5)
                                    .padding(.bottom, 4)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .contextMenu {
                        Button {
                            if fasted { store.ramadanFastedDays.remove(day) } else { store.ramadanFastedDays.insert(day) }
                        } label: {
                            Label(isEN ? "Fasted" : "Puasa", systemImage: "checkmark.circle")
                        }
                        Button {
                            if tarawih { store.ramadanTarawihDays.remove(day) } else { store.ramadanTarawihDays.insert(day) }
                        } label: {
                            Label("Tarawih", systemImage: "moon.stars")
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
                Text(isEN ? "Tap mark · Hold open" : "Ketuk tandai · Tahan buka")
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
                    .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 11, style: .continuous))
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
                            Label(done ? (isEN ? "Unread" : "Belum") : (isEN ? "Completed" : "Selesai"), systemImage: "checkmark")
                        }
                    }
                }
            }
        }
        .padding(14)
        .quranEditorialSurface(cornerRadius: 18)
    }

    private func ramadanDuasSection(tokens t: QuranThemeTokens, inRamadan: Bool, isEN: Bool) -> some View {
        let items = inRamadan
            ? QuranDailyMuslimLibrary.ramadanDuas
            : QuranDailyMuslimLibrary.ramadanDuas.filter { $0.id == "ramadan-iftar" }

        return VStack(spacing: 10) {
            ForEach(items) { item in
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

