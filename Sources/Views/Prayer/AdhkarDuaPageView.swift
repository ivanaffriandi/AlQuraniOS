import SwiftUI

// MARK: - Dedicated Full-Screen Native Adhkar, Qur'anic Du'a & Haptic Tasbih Page (Zero Drawer, Zero Clipping!)

struct AdhkarDuaPageView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss

    @State private var category: AdhkarCategory = .morning
    @State private var showTasbihMode: Bool = false
    @State private var fontBoost: Double = 0
    @State private var didSeedInitialCategory: Bool = false

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private struct TasbihPhraseOption: Identifiable {
        let id: Int
        let arabic: String
        let latin: String
        let meaningEN: String
        let meaningID: String
    }

    private static let tasbihPhrases: [TasbihPhraseOption] = [
        TasbihPhraseOption(id: 0, arabic: "سُبْحَانَ اللَّهِ", latin: "SubhanAllah", meaningEN: "Glory be to Allah", meaningID: "Mahasuci Allah"),
        TasbihPhraseOption(id: 1, arabic: "الْحَمْدُ لِلَّهِ", latin: "Alhamdulillah", meaningEN: "All praise is due to Allah", meaningID: "Segala puji bagi Allah"),
        TasbihPhraseOption(id: 2, arabic: "اللَّهُ أَكْبَرُ", latin: "Allahu Akbar", meaningEN: "Allah is the Greatest", meaningID: "Allah Mahabesar"),
        TasbihPhraseOption(id: 3, arabic: "أَسْتَغْفِرُ اللَّهَ", latin: "Astaghfirullah", meaningEN: "I seek forgiveness from Allah", meaningID: "Aku memohon ampun kepada Allah"),
        TasbihPhraseOption(id: 4, arabic: "لَا إِلَٰهَ إِلَّا اللَّهُ", latin: "La ilaha illallah", meaningEN: "There is no deity worthy of worship except Allah", meaningID: "Tiada Tuhan selain Allah")
    ]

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

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    if showTasbihMode {
                        tasbihWorkspace(tokens: t, lang: lang, isEN: isEN)
                    } else {
                        categorySelectorStrip(tokens: t, lang: lang)

                        if category == .quranicDua {
                            quranicDuaList(tokens: t, lang: lang, isEN: isEN)
                        } else {
                            adhkarCategoryList(tokens: t, lang: lang, isEN: isEN)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 64)
                .padding(.bottom, max(68, QuranDeviceMetrics.rawBottomInset + 40))
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .ignoresSafeArea(edges: .bottom)
            .quranStatusBarScrollBlur()

            // Floating Native iOS 26 / 27 Liquid Glass Header Bar
            adhkarGlassHeaderContainer {
                HStack(spacing: 8) {
                    Button {
                        QuranHaptics.light()
                        dismiss()
                    } label: {
                        QuranRoundedIcon(glyph: .backArrow, size: 15, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isEN ? "Back" : "Kembali")

                    Text(showTasbihMode ? L.tasbihTitle(lang) : (isEN ? "Adhkar & Du'a" : "Dzikir & Doa"))
                        .font(.system(size: 15.5, weight: .semibold))
                        .tracking(-0.15)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .padding(.horizontal, 15)
                        .frame(height: 40)
                        .quranGlassCapsule(interactive: false)

                    Spacer(minLength: 4)

                    if !showTasbihMode {
                        Button {
                            QuranHaptics.light()
                            withAnimation(QuranLiquidSpring.morph) {
                                fontBoost = (fontBoost >= 4) ? -2 : (fontBoost + 2)
                            }
                        } label: {
                            Text("Aa")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(fontBoost == 0 ? t.primaryInk : t.accent)
                                .frame(width: 40, height: 40)
                                .contentShape(Circle())
                                .quranGlassOrb(interactive: true)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(isEN ? "Text Size" : "Ukuran Teks")
                    }

                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.viscous) {
                            showTasbihMode.toggle()
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: showTasbihMode ? "text.book.closed" : "circle.dotted")
                                .font(.system(size: 12.5, weight: .semibold))
                            Text(showTasbihMode ? (isEN ? "Adhkar" : "Dzikir") : L.tasbihTitle(lang))
                                .font(.system(size: 13, weight: .semibold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 14)
                        .frame(height: 40)
                        .contentShape(Capsule())
                        .quranGlassCapsule(interactive: true)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .zIndex(20)
        }
        .ignoresSafeArea(edges: .bottom)
        .onAppear {
            guard !didSeedInitialCategory else { return }
            didSeedInitialCategory = true
            category = store.initialAdhkarCategory ?? AdhkarCategory.recommendedForCurrentHour()
            store.initialAdhkarCategory = nil
        }
    }

    @ViewBuilder
    private func adhkarGlassHeaderContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 8) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }

    private func categorySelectorStrip(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        QuranScrollablePillTrack(bleedLeading: 2, bleedTrailing: 2, featherWidth: 18) {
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
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        .foregroundStyle(selected ? t.primaryButtonLabel : t.primaryInk)
                        .padding(.horizontal, 14)
                        .frame(height: 36)
                        .background(selected ? t.accent : t.elevatedSurface, in: Capsule())
                        .overlay(
                            Capsule()
                                .strokeBorder(selected ? Color.clear : t.hairline, lineWidth: 0.75)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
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
            // Session Progress Card
            VStack(spacing: 9) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(category.title(for: lang))
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text(
                            isEN
                                ? "\(doneTotal) of \(items.count) remembrances completed"
                                : "\(doneTotal) dari \(items.count) dzikir selesai"
                        )
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        .foregroundStyle(doneTotal == items.count && !items.isEmpty ? t.accent : t.secondaryInk)
                    }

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
                                .padding(.horizontal, 12)
                                .frame(height: 28)
                                .background(t.accent.opacity(0.12), in: Capsule())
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
                .frame(height: 5)
            }
            .padding(15)
            .quranEditorialSurface(cornerRadius: 18)

            // Unclipped Editorial Dhikr Cards
            ForEach(Array(items.enumerated()), id: \.element.id) { idx, entry in
                let count = store.adhkarCountsToday[entry.id] ?? 0
                let clampedCount = min(count, entry.targetCount)
                let isDone = (count >= entry.targetCount)
                let itemFrac = Double(clampedCount) / Double(max(1, entry.targetCount))

                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top, spacing: 10) {
                        Text(String(format: "%02d", idx + 1))
                            .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                            .foregroundStyle(isDone ? t.primaryButtonLabel : t.accent)
                            .frame(width: 28, height: 28)
                            .background(
                                isDone ? t.accent : t.accent.opacity(0.13),
                                in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                            )

                        Text(entry.title(for: lang))
                            .font(.system(size: 15.5, weight: .semibold))
                            .tracking(-0.2)
                            .foregroundStyle(t.primaryInk)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        if let sNum = entry.surahNumber, let aNum = entry.ayahNumber {
                            Button {
                                QuranHaptics.light()
                                let p = repository.ayah(surah: sNum, ayah: aNum)?.page
                                store.openSurah(sNum, ayah: aNum, page: p)
                            } label: {
                                HStack(spacing: 3) {
                                    Text("QS. \(sNum):\(aNum)")
                                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                    Image(systemName: "arrow.up.right")
                                        .font(.system(size: 9, weight: .bold))
                                }
                                .foregroundStyle(t.accent)
                                .padding(.horizontal, 9.5)
                                .frame(height: 26)
                                .background(t.accent.opacity(0.11), in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .fixedSize()
                        }
                    }

                    if store.showArabic {
                        QuranArabicText(
                            text: entry.arabic,
                            font: store.arabicFontChoice.swiftUIFont(size: arabSize),
                            color: t.primaryInk,
                            lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 12)
                        )
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(16)
                        .frame(maxWidth: .infinity)
                        .background(
                            t.insetSurface.opacity(0.55),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                    }

                    Text(entry.translation(for: lang))
                        .font(.system(size: transSize, weight: .regular))
                        .foregroundStyle(t.primaryInk.opacity(0.88))
                        .lineSpacing(5.2)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "books.vertical")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(t.softGold)
                            .padding(.top, 2)
                        Text(entry.source(for: lang))
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Button {
                        withAnimation(QuranLiquidSpring.morph) {
                            store.incrementAdhkar(id: entry.id, target: entry.targetCount)
                        }
                    } label: {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(isDone ? t.accent : t.insetSurface)

                                if !isDone && clampedCount > 0 {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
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
                                .padding(.horizontal, 15)
                            }
                        }
                        .frame(height: 44)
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
                        HStack(alignment: .top, spacing: 10) {
                            Text(String(format: "%02d", idx + 1))
                                .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                                .foregroundStyle(t.accent)
                                .frame(width: 28, height: 28)
                                .background(t.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(ref.label(for: lang))
                                    .font(.system(size: 15.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text("QS. \(s.name) · \(s.number):\(a.number)")
                                    .font(.system(size: 12, weight: .medium).monospacedDigit())
                                    .foregroundStyle(t.accent)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        if store.showArabic {
                            QuranArabicText(
                                text: a.arabic,
                                font: store.arabicFontChoice.swiftUIFont(size: arabSize),
                                color: t.primaryInk,
                                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 12)
                            )
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(16)
                            .frame(maxWidth: .infinity)
                            .background(
                                t.insetSurface.opacity(0.55),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                        }

                        Text(a.translation(for: lang))
                            .font(.system(size: transSize, weight: .regular))
                            .foregroundStyle(t.primaryInk.opacity(0.88))
                            .lineSpacing(5.2)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Button {
                            QuranHaptics.light()
                            store.openSurah(s.number, ayah: a.number, page: a.page)
                        } label: {
                            HStack(spacing: 6) {
                                QuranRoundedIcon(glyph: .mushafBook, size: 13, weight: .semibold)
                                Text(isEN ? "Open in Surah \(s.name)" : "Buka di Surah \(s.name)")
                                    .font(.system(size: 13, weight: .semibold))
                            }
                            .foregroundStyle(t.accent)
                            .frame(maxWidth: .infinity)
                            .frame(height: 42)
                            .background(t.accent.opacity(0.11), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(18)
                    .quranEditorialSurface(cornerRadius: 22)
                }
            }
        }
    }

    private func tasbihWorkspace(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        let cycle = max(1, store.tasbihCycle)
        let inCycle = store.tasbihCount % cycle
        let displayProgress = (store.tasbihCount > 0 && inCycle == 0) ? 1.0 : Double(inCycle) / Double(cycle)
        let rounds = store.tasbihCount / cycle
        let activePhrase = Self.tasbihPhrases[min(Self.tasbihPhrases.count - 1, max(0, store.tasbihPhraseIndex))]

        return VStack(spacing: 18) {
            // Phrase Selector Strip
            QuranScrollablePillTrack(bleedLeading: 2, bleedTrailing: 2, featherWidth: 16) {
                HStack(spacing: 8) {
                    ForEach(Self.tasbihPhrases) { p in
                        let selected = (store.tasbihPhraseIndex == p.id)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                store.tasbihPhraseIndex = p.id
                            }
                        } label: {
                            Text(p.latin)
                                .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                                .foregroundStyle(selected ? t.primaryButtonLabel : t.primaryInk)
                                .padding(.horizontal, 14)
                                .frame(height: 34)
                                .background(selected ? t.accent : t.elevatedSurface, in: Capsule())
                                .overlay(
                                    Capsule()
                                        .strokeBorder(selected ? Color.clear : t.hairline, lineWidth: 0.75)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Active Dhikr Card
            VStack(spacing: 8) {
                Text(activePhrase.arabic)
                    .font(store.arabicFontChoice.swiftUIFont(size: 32))
                    .foregroundStyle(t.primaryInk)
                    .multilineTextAlignment(.center)
                    .padding(.vertical, 4)
                    .environment(\.layoutDirection, .rightToLeft)

                Text(isEN ? activePhrase.meaningEN : activePhrase.meaningID)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            .quranEditorialSurface(cornerRadius: 22)

            // Cycle Selector + Reset Row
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
                            .font(.system(size: 13, weight: active ? .semibold : .medium).monospacedDigit())
                            .foregroundStyle(active ? t.primaryButtonLabel : t.primaryInk)
                            .padding(.horizontal, 15)
                            .frame(height: 34)
                            .background(active ? t.accent : t.elevatedSurface, in: Capsule())
                            .overlay(Capsule().strokeBorder(active ? Color.clear : t.hairline, lineWidth: 0.75))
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
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)
                        .padding(.horizontal, 14)
                        .frame(height: 34)
                        .quranGlassCapsule(interactive: true)
                }
                .buttonStyle(.plain)
            }

            // Large Tactile Liquid Glass Counter Ring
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
                        .fill(t.elevatedSurface)
                        .frame(width: 226, height: 226)
                        .shadow(color: Color.black.opacity(isDarkResolved ? 0.24 : 0.06), radius: 18, x: 0, y: 8)

                    Circle()
                        .stroke(t.insetSurface, lineWidth: 7)
                        .frame(width: 202, height: 202)

                    Circle()
                        .trim(from: 0, to: displayProgress)
                        .stroke(t.accent, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 202, height: 202)
                        .animation(QuranLiquidSpring.morph, value: displayProgress)

                    VStack(spacing: 5) {
                        Text("\(store.tasbihCount)")
                            .font(.system(size: 48, weight: .semibold).monospacedDigit())
                            .tracking(-1.2)
                            .foregroundStyle(t.primaryInk)
                            .contentTransition(.numericText())

                        Text("\(inCycle) / \(cycle) · \(isEN ? "Round" : "Putaran") \(rounds + 1)")
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)

                        Text(isEN ? "Tap circle to count" : "Ketuk lingkaran untuk dzikir")
                            .font(.system(size: 11.5, weight: .regular))
                            .foregroundStyle(t.secondaryInk)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .contentShape(Circle())
            }
            .quranLiquidPress(intensity: 0.85)
        }
    }
}

