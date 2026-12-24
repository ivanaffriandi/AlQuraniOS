import SwiftUI
import UIKit

// MARK: - Living Color-Shifting Adhkar & Qur'anic Du'a Page + Native Liquid Glass Wheel Tasbih Drawer

struct AdhkarDuaPageView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss

    @State private var category: AdhkarCategory = .morning
    @State private var showTasbihDrawer: Bool = false
    @State private var didSeedInitialCategory: Bool = false
    @State private var pulsedEntryID: String? = nil
    @State private var manualStageOverrides: [String: Int] = [:]
    @Namespace private var adhkarCategoryNamespace

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var kenyalLiquidSpring: Animation {
        .interpolatingSpring(mass: 0.46, stiffness: 300, damping: 18.5)
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollViewReader { scrollProxy in
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        categorySelectorStrip(tokens: t, lang: lang)

                        Group {
                            if category == .quranicDua {
                                quranicDuaList(tokens: t, lang: lang)
                            } else {
                                adhkarCategoryList(tokens: t, lang: lang, scrollProxy: scrollProxy)
                            }
                        }
                        .id(category)
                        .transition(
                            .asymmetric(
                                insertion: AnyTransition(.blurReplace).combined(with: .offset(y: 6)),
                                removal: AnyTransition(.blurReplace)
                            )
                        )
                    }
                    .padding(.horizontal, 18)
                    .quranSmartBottomClearance(hasNavbar: false)
                    .quranAdaptiveCanvasColumn()
                }
                .ignoresSafeArea(edges: .bottom)
                .quranSubpageScrollTopClearance()
                .quranStatusBarScrollBlur()
            }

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
                    .accessibilityLabel(L.m(lang, en: "Back", id: "Kembali", nl: "Terug", fr: "Retour", de: "Zurück", zh: "返回", ja: "戻る"))

                    Text(L.m(lang, en: "Adhkar & Du'a", id: "Dzikir & Doa", nl: "Adhkar & Du'a", fr: "Adhkar & Du'a", de: "Adhkar & Du'a", zh: "赞念与祈祷", ja: "ズィクルと祈り"))
                        .font(.system(size: 15, weight: .semibold))
                        .tracking(-0.15)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .padding(.horizontal, 15)
                        .frame(height: 40)
                        .quranGlassCapsule(interactive: false)

                    Spacer(minLength: 4)

                    // Opens Tactile Tasbih in a Native Liquid Glass Drawer (With iOS Drum Wheel Dhikr Scroller!)
                    Button {
                        QuranHaptics.selection()
                        showTasbihDrawer = true
                    } label: {
                        HStack(spacing: 6) {
                            QuranAdhkarBeadsIcon(size: 14.5, strokeWidth: 1.75)
                            Text(L.tasbihTitle(lang))
                                .font(.system(size: 13, weight: .semibold))
                                .lineLimit(1)
                            if store.tasbihCount > 0 {
                                Text("\(store.tasbihCount)")
                                    .font(.system(size: 11, weight: .bold).monospacedDigit())
                                    .foregroundStyle(t.softGold)
                                    .contentTransition(.numericText())
                            }
                        }
                        .foregroundStyle(t.primaryInk)
                        .padding(.horizontal, 14)
                        .frame(height: 40)
                        .contentShape(Capsule())
                        .quranGlassCapsule(interactive: true)
                    }
                    .quranLiquidPress(intensity: 1.18)
                }
            }
            .quranSubpageFloatingHeaderAnchor()
            .zIndex(20)
        }
        .ignoresSafeArea(edges: .bottom)
        .quranDrawer(isPresented: $showTasbihDrawer) {
            TasbihWheelDrawerSheet()
                .environmentObject(store)
        }
        .onAppear {
            guard !didSeedInitialCategory else { return }
            didSeedInitialCategory = true
            category = store.initialAdhkarCategory ?? AdhkarCategory.recommendedForCurrentHour(presetID: store.prayerCityPresetID)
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
        QuranScrollablePillTrack(bleedLeading: 2, bleedTrailing: 2, featherWidth: 16) {
            HStack(spacing: 6) {
                ForEach(AdhkarCategory.allCases) { item in
                    let selected = (category == item)
                    Button {
                        QuranHaptics.selection()
                        withAnimation(kenyalLiquidSpring) {
                            category = item
                        }
                    } label: {
                        Text(item.title(for: lang))
                            .font(.system(size: 13, weight: selected ? .semibold : .medium))
                            .foregroundStyle(selected ? t.primaryButtonLabel : t.primaryInk.opacity(0.86))
                            .fixedSize(horizontal: true, vertical: false)
                            .padding(.horizontal, 14)
                            .frame(height: 35)
                            .background {
                                if selected {
                                    Capsule(style: .continuous)
                                        .fill(t.accent)
                                        .matchedGeometryEffect(id: "adhkarCategoryActivePill", in: adhkarCategoryNamespace)
                                } else {
                                    Capsule(style: .continuous)
                                        .fill(t.elevatedSurface.opacity(isDarkResolved ? 0.72 : 0.85))
                                        .overlay(
                                            Capsule(style: .continuous)
                                                .strokeBorder(t.hairline, lineWidth: 0.75)
                                        )
                                }
                            }
                    }
                    .quranLiquidPress(intensity: 1.15)
                }
            }
        }
    }

    private struct DhikrCardAuraPalette {
        let gradientStops: [Color]
        let fillStrength: Double
        let primaryInk: Color
        let secondaryInk: Color
        let activeTint: Color
        let badgeFill: Color
        let badgeInk: Color
        let borderTint: Color
    }

    /// Computes a theme-harmonized gradient that progressively shifts hue AND deepens into a rich, pekat saturated gradient as count approaches target!
    private func dhikrTapPalette(
        count: Int,
        target: Int,
        tokens t: QuranThemeTokens,
        isDark: Bool
    ) -> DhikrCardAuraPalette {
        guard count > 0 else {
            return DhikrCardAuraPalette(
                gradientStops: [.clear, .clear],
                fillStrength: 0,
                primaryInk: t.primaryInk,
                secondaryInk: t.secondaryInk.opacity(0.95),
                activeTint: t.accent,
                badgeFill: t.accent.opacity(isDark ? 0.16 : 0.11),
                badgeInk: t.accent,
                borderTint: t.hairline
            )
        }

        let frac = min(1.0, max(0.0, Double(count) / Double(max(1, target))))
        // Smooth nonlinear saturation curve: visible tint on tap 1, progressively deeper & pekat up to 100%!
        let saturationCurve = min(1.0, 0.24 + 0.76 * pow(frac, 0.82))

        // Rich, velvety jewel/earth gradient stops tailored to the active theme (deep enough for crisp luminous white ink when pekat!)
        let richStops: (c1: Color, c2: Color, c3: Color) = {
            switch theme {
            case .madinah, .jumuah, .eid:
                return (
                    Color(red: 0.07, green: 0.42, blue: 0.33),
                    Color(red: 0.05, green: 0.30, blue: 0.26),
                    Color(red: 0.38, green: 0.31, blue: 0.12)
                )
            case .sage:
                return (
                    Color(red: 0.13, green: 0.44, blue: 0.35),
                    Color(red: 0.09, green: 0.32, blue: 0.28),
                    Color(red: 0.26, green: 0.35, blue: 0.22)
                )
            case .mist:
                return (
                    Color(red: 0.11, green: 0.39, blue: 0.62),
                    Color(red: 0.08, green: 0.27, blue: 0.49),
                    Color(red: 0.14, green: 0.22, blue: 0.44)
                )
            case .dusk:
                return (
                    Color(red: 0.35, green: 0.24, blue: 0.58),
                    Color(red: 0.24, green: 0.16, blue: 0.45),
                    Color(red: 0.42, green: 0.26, blue: 0.38)
                )
            case .linen:
                return (
                    Color(red: 0.58, green: 0.28, blue: 0.20),
                    Color(red: 0.44, green: 0.20, blue: 0.16),
                    Color(red: 0.52, green: 0.33, blue: 0.16)
                )
            case .dune, .ramadan:
                return (
                    Color(red: 0.58, green: 0.38, blue: 0.12),
                    Color(red: 0.42, green: 0.26, blue: 0.10),
                    Color(red: 0.26, green: 0.21, blue: 0.14)
                )
            case .ink:
                return (
                    Color(red: 0.20, green: 0.23, blue: 0.28),
                    Color(red: 0.12, green: 0.14, blue: 0.18),
                    Color(red: 0.28, green: 0.24, blue: 0.18)
                )
            case .ivory:
                return (
                    Color(red: 0.13, green: 0.35, blue: 0.56),
                    Color(red: 0.09, green: 0.24, blue: 0.42),
                    Color(red: 0.34, green: 0.28, blue: 0.16)
                )
            }
        }()

        // Calibrated luminance threshold: switch to luminous white ink ONLY when composite card surface is genuinely deep (>= 0.68 in Light Mode),
        // preventing mid-progress white-on-pastel washout and eliminating gold-on-gold badge collisions!
        let fillAlpha = isDark
            ? (0.26 + 0.70 * saturationCurve)
            : (0.14 + 0.82 * saturationCurve)

        let usesLuminousLightInk = isDark || fillAlpha >= 0.68
        let luminousInk = Color(red: 0.98, green: 0.97, blue: 0.95)
        let darkOnGoldInk = Color(red: 0.11, green: 0.09, blue: 0.05)
        let goldHighlight = Color(red: 0.96, green: 0.82, blue: 0.48)

        let resolvedPrimaryInk = usesLuminousLightInk ? luminousInk : t.primaryInk
        let resolvedSecondaryInk = usesLuminousLightInk ? luminousInk.opacity(0.88) : t.secondaryInk.opacity(0.95)
        let resolvedTint = usesLuminousLightInk
            ? (frac >= 0.999 ? goldHighlight : luminousInk)
            : t.accent
        let resolvedBadgeFill = usesLuminousLightInk
            ? (frac >= 0.999 ? goldHighlight : Color.white.opacity(0.20))
            : t.accent.opacity(0.15)
        let resolvedBadgeInk = usesLuminousLightInk
            ? (frac >= 0.999 ? darkOnGoldInk : luminousInk)
            : t.accent
        let resolvedBorder = usesLuminousLightInk
            ? (frac >= 0.999 ? goldHighlight.opacity(0.62) : Color.white.opacity(0.30))
            : t.accent.opacity(0.32 + 0.25 * frac)

        let stops: [Color]
        if frac < 0.45 {
            stops = [
                richStops.c1.opacity(fillAlpha),
                richStops.c2.opacity(fillAlpha * 0.76)
            ]
        } else if frac < 0.999 {
            stops = [
                richStops.c1.opacity(fillAlpha),
                richStops.c2.opacity(fillAlpha * 0.95),
                richStops.c3.opacity(fillAlpha * 0.88)
            ]
        } else {
            // 100% Completed: Full pekat deep gradient kissed with warm golden sanctuary glow!
            stops = [
                richStops.c1.opacity(0.96),
                richStops.c2.opacity(0.97),
                richStops.c3.opacity(0.96)
            ]
        }

        return DhikrCardAuraPalette(
            gradientStops: stops,
            fillStrength: fillAlpha,
            primaryInk: resolvedPrimaryInk,
            secondaryInk: resolvedSecondaryInk,
            activeTint: resolvedTint,
            badgeFill: resolvedBadgeFill,
            badgeInk: resolvedBadgeInk,
            borderTint: resolvedBorder
        )
    }

    private func resolveActiveStageInfo(
        for entry: AdhkarEntry,
        clampedCount: Int
    ) -> (activeIndex: Int, stageProgress: Int, stageTarget: Int, stage: AdhkarSubStage)? {
        guard !entry.stages.isEmpty else { return nil }
        if let manualIdx = manualStageOverrides[entry.id],
           manualIdx >= 0 && manualIdx < entry.stages.count,
           clampedCount >= entry.targetCount {
            let st = entry.stages[manualIdx]
            return (manualIdx, st.repetitions, st.repetitions, st)
        }

        // Compute natural stage from cumulative tap count, or allow manual inspection override
        var cumulative = 0
        var naturalIndex = entry.stages.count - 1
        var naturalInStage = entry.stages.last?.repetitions ?? 1
        for (idx, st) in entry.stages.enumerated() {
            if clampedCount < cumulative + st.repetitions {
                naturalIndex = idx
                naturalInStage = max(0, clampedCount - cumulative)
                break
            }
            cumulative += st.repetitions
        }

        if let manualIdx = manualStageOverrides[entry.id],
           manualIdx >= 0 && manualIdx < entry.stages.count {
            let st = entry.stages[manualIdx]
            var priorSum = 0
            for i in 0..<manualIdx { priorSum += entry.stages[i].repetitions }
            let stageDone = min(st.repetitions, max(0, clampedCount - priorSum))
            return (manualIdx, stageDone, st.repetitions, st)
        }

        let activeStage = entry.stages[naturalIndex]
        let resolvedStageDone = clampedCount >= entry.targetCount ? activeStage.repetitions : naturalInStage
        return (naturalIndex, resolvedStageDone, activeStage.repetitions, activeStage)
    }

    private func triggerDhikrCardTap(
        entry: AdhkarEntry,
        allItems: [AdhkarEntry],
        scrollProxy: ScrollViewProxy
    ) {
        let current = store.adhkarCountsToday[entry.id] ?? 0
        guard current < entry.targetCount else { return }
        manualStageOverrides.removeValue(forKey: entry.id)
        pulsedEntryID = entry.id
        let nextCount = current + 1
        withAnimation(kenyalLiquidSpring) {
            store.incrementAdhkar(id: entry.id, target: entry.targetCount)
        }
        if nextCount >= entry.targetCount {
            QuranHaptics.success()
            // Smart Auto-Advance: gently glide the next incomplete Adhkar card into view!
            if let curIdx = allItems.firstIndex(where: { $0.id == entry.id }) {
                let tail = Array(allItems.suffix(from: min(allItems.count, curIdx + 1))) + Array(allItems.prefix(curIdx))
                if let nextIncomplete = tail.first(where: { (store.adhkarCountsToday[$0.id] ?? 0) < $0.targetCount }) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
                        withAnimation(QuranLiquidSpring.viscous) {
                            scrollProxy.scrollTo("adhkar-card-\(nextIncomplete.id)", anchor: .center)
                        }
                    }
                }
            }
        } else {
            QuranHaptics.medium()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            if pulsedEntryID == entry.id {
                withAnimation(.interpolatingSpring(mass: 0.42, stiffness: 320, damping: 17)) {
                    pulsedEntryID = nil
                }
            }
        }
    }

    private func adhkarCategoryList(tokens t: QuranThemeTokens, lang: AppLanguage, scrollProxy: ScrollViewProxy) -> some View {
        let items = QuranDailyMuslimLibrary.entries(for: category)
        let isDark = isDarkResolved
        let doneTotal = items.filter { (store.adhkarCountsToday[$0.id] ?? 0) >= $0.targetCount }.count
        let anyCounted = items.contains { (store.adhkarCountsToday[$0.id] ?? 0) > 0 }
        let frac = items.isEmpty ? 0.0 : Double(doneTotal) / Double(items.count)
        let arabSize = max(25, min(35, store.arabicFontSize - 1))
        let transSize = max(14.0, min(18.0, store.translationFontSize))
        let nextFocusID = items.first(where: { (store.adhkarCountsToday[$0.id] ?? 0) < $0.targetCount })?.id

        return VStack(alignment: .leading, spacing: 12) {
            // Minimalist Liquid Glass Progress Strip
            HStack(spacing: 11) {
                Text("\(doneTotal)/\(items.count)")
                    .font(.system(size: 12.5, weight: .bold).monospacedDigit())
                    .foregroundStyle(doneTotal == items.count && !items.isEmpty ? t.softGold : t.primaryInk)
                    .contentTransition(.numericText())

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(t.insetSurface)
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [t.accent, doneTotal == items.count ? t.softGold : t.accent.opacity(0.82)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(doneTotal > 0 ? 8 : 0, geo.size.width * frac))
                            .animation(kenyalLiquidSpring, value: frac)
                    }
                }
                .frame(height: 5)

                if anyCounted {
                    Button {
                        QuranHaptics.light()
                        withAnimation(kenyalLiquidSpring) {
                            manualStageOverrides.removeAll()
                            for entry in items {
                                store.adhkarCountsToday[entry.id] = 0
                            }
                        }
                    } label: {
                        Text(L.resetLabel(lang))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(t.secondaryInk)
                    }
                    .buttonStyle(.plain)
                    .transition(.blurReplace)
                }
            }
            .padding(.horizontal, 15)
            .frame(height: 40)
            .quranGlassCapsule(interactive: false)

            // Living Color-Shifting Dhikr Cards (Every Tap Evolves the Card's Theme-Harmonized Aura!)
            LazyVStack(spacing: 12) {
                ForEach(Array(items.enumerated()), id: \.element.id) { idx, entry in
                    let count = store.adhkarCountsToday[entry.id] ?? 0
                    let clampedCount = min(count, entry.targetCount)
                    let isDone = (count >= entry.targetCount)
                    let itemFrac = Double(clampedCount) / Double(max(1, entry.targetCount))
                    let isPulsing = (pulsedEntryID == entry.id)
                    let isNextRecommended = (!isDone && nextFocusID == entry.id && anyCounted)
                    let aura = dhikrTapPalette(count: clampedCount, target: entry.targetCount, tokens: t, isDark: isDark)
                    let cardShape = RoundedRectangle(cornerRadius: 22, style: .continuous)
                    let stageInfo = resolveActiveStageInfo(for: entry, clampedCount: clampedCount)
                    let displayedArabic = stageInfo?.stage.arabic ?? entry.arabic
                    let displayedTranslation = stageInfo?.stage.translation(for: lang) ?? entry.translation(for: lang)
                    let linkedSurah = stageInfo?.stage.surahNumber ?? entry.surahNumber
                    let linkedAyah = stageInfo?.stage.ayahNumber ?? entry.ayahNumber

                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .center, spacing: 9) {
                            ZStack {
                                Circle()
                                    .fill(aura.badgeFill)
                                if isDone {
                                    QuranRoundedIcon(glyph: .checkMark, size: 10, strokeWidth: 2.3)
                                        .foregroundStyle(aura.badgeInk)
                                } else {
                                    Text("\(idx + 1)")
                                        .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                                        .foregroundStyle(aura.badgeInk)
                                }
                            }
                            .frame(width: 26, height: 26)

                            Text(entry.title(for: lang))
                                .font(.system(size: 15, weight: .semibold))
                                .tracking(-0.2)
                                .foregroundStyle(aura.primaryInk)
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            if let sNum = linkedSurah, let aNum = linkedAyah {
                                Button {
                                    QuranHaptics.light()
                                    let p = repository.ayah(surah: sNum, ayah: aNum)?.page
                                    store.openSurah(sNum, ayah: aNum, page: p)
                                } label: {
                                    HStack(spacing: 3) {
                                        Text("\(sNum):\(aNum)")
                                            .font(.system(size: 11, weight: .bold).monospacedDigit())
                                        Image(systemName: "arrow.up.right")
                                            .font(.system(size: 8.5, weight: .bold))
                                    }
                                    // Always use `aura.badgeInk` on `aura.badgeFill` — crystal-clear contrast in every state!
                                    .foregroundStyle(aura.badgeInk)
                                    .padding(.horizontal, 9.5)
                                    .frame(height: 24)
                                    .background(aura.badgeFill, in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        // Multi-Surah Smart Stage Switcher (e.g., Al-Ikhlas -> Al-Falaq -> An-Nas!)
                        if !entry.stages.isEmpty, let stageInfo {
                            HStack(spacing: 6) {
                                ForEach(Array(entry.stages.enumerated()), id: \.element.id) { sIdx, st in
                                    let stageStart = entry.stages.prefix(sIdx).reduce(0) { $0 + $1.repetitions }
                                    let stageDone = min(st.repetitions, max(0, clampedCount - stageStart))
                                    let stageComplete = (stageDone >= st.repetitions)
                                    let isViewingStage = (stageInfo.activeIndex == sIdx)

                                    Button {
                                        QuranHaptics.selection()
                                        withAnimation(kenyalLiquidSpring) {
                                            manualStageOverrides[entry.id] = sIdx
                                        }
                                    } label: {
                                        HStack(spacing: 4) {
                                            if stageComplete {
                                                Image(systemName: "checkmark")
                                                    .font(.system(size: 8.5, weight: .bold))
                                            }
                                            Text(st.label(for: lang))
                                                .font(.system(size: 11.5, weight: isViewingStage ? .bold : .medium))
                                                .lineLimit(1)
                                            if st.repetitions > 1 {
                                                Text("\(stageDone)/\(st.repetitions)")
                                                    .font(.system(size: 10, weight: .semibold).monospacedDigit())
                                                    .opacity(0.85)
                                            }
                                        }
                                        .foregroundStyle(isViewingStage ? aura.badgeInk : aura.primaryInk.opacity(0.82))
                                        .padding(.horizontal, 9)
                                        .frame(height: 26)
                                        .frame(maxWidth: .infinity)
                                        .background(
                                            isViewingStage
                                                ? aura.badgeFill
                                                : aura.badgeFill.opacity(0.38),
                                            in: Capsule(style: .continuous)
                                        )
                                        .overlay(
                                            Capsule(style: .continuous)
                                                .strokeBorder(isViewingStage ? aura.borderTint : Color.clear, lineWidth: 0.75)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        if store.showArabic {
                            QuranArabicText(
                                text: displayedArabic,
                                font: store.arabicFontChoice.swiftUIFont(size: arabSize),
                                color: aura.primaryInk,
                                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 12)
                            )
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.vertical, 2)
                            .frame(maxWidth: .infinity)
                            .id("adhkar-ar-\(entry.id)-\(stageInfo?.stage.id ?? "base")")
                            .transition(.blurReplace)
                        }

                        Text(displayedTranslation)
                            .font(.system(size: transSize, weight: .regular))
                            .foregroundStyle(aura.secondaryInk)
                            .lineSpacing(4.8)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id("adhkar-tr-\(entry.id)-\(stageInfo?.stage.id ?? "base")")
                            .transition(.blurReplace)

                        Divider().overlay(aura.borderTint.opacity(0.60))

                        HStack(alignment: .center, spacing: 10) {
                            Text(entry.source(for: lang))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(aura.secondaryInk.opacity(0.86))
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            if clampedCount > 0 && !isDone {
                                Button {
                                    QuranHaptics.light()
                                    withAnimation(kenyalLiquidSpring) {
                                        manualStageOverrides.removeValue(forKey: entry.id)
                                        store.adhkarCountsToday[entry.id] = max(0, clampedCount - 1)
                                    }
                                } label: {
                                    Image(systemName: "arrow.uturn.backward")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(aura.badgeInk)
                                        .frame(width: 30, height: 30)
                                        .background(aura.badgeFill, in: Circle())
                                }
                                .buttonStyle(.plain)
                                .transition(QuranTransition.microPop)
                            }

                            Button {
                                if isDone {
                                    QuranHaptics.light()
                                    withAnimation(kenyalLiquidSpring) {
                                        manualStageOverrides.removeValue(forKey: entry.id)
                                        store.adhkarCountsToday[entry.id] = 0
                                    }
                                } else {
                                    triggerDhikrCardTap(entry: entry, allItems: items, scrollProxy: scrollProxy)
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    if isDone {
                                        QuranRoundedIcon(glyph: .checkMark, size: 10, strokeWidth: 2.2)
                                    }
                                    Text(
                                        isDone
                                            ? L.doneLabel(lang)
                                            : (stageInfo != nil
                                                ? "\(stageInfo!.stage.label(for: lang)) · \(stageInfo!.stageProgress)/\(stageInfo!.stageTarget)"
                                                : "\(clampedCount) / \(entry.targetCount)")
                                    )
                                    .font(.system(size: 12.2, weight: .bold).monospacedDigit())
                                    .lineLimit(1)
                                    .contentTransition(.numericText())
                                }
                                .foregroundStyle(aura.badgeInk)
                                .padding(.horizontal, 13)
                                .frame(height: 34)
                                .background {
                                    GeometryReader { g in
                                        ZStack(alignment: .leading) {
                                            Capsule(style: .continuous)
                                                .fill(aura.badgeFill)
                                            if !isDone && clampedCount > 0 {
                                                Capsule(style: .continuous)
                                                    .fill(aura.activeTint.opacity(0.22))
                                                    .frame(width: max(12, g.size.width * itemFrac))
                                            }
                                        }
                                    }
                                }
                                .clipShape(Capsule(style: .continuous))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(isDone ? Color.clear : aura.borderTint, lineWidth: 0.85)
                                )
                            }
                            .quranLiquidPress(intensity: 1.25)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 16)
                    .background {
                        ZStack {
                            cardShape.fill(t.elevatedSurface)
                            if clampedCount > 0 {
                                cardShape.fill(
                                    LinearGradient(
                                        colors: aura.gradientStops,
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                // Rising liquid saturation wave proportional to tap progress!
                                GeometryReader { geo in
                                    let fillH = geo.size.height * CGFloat(min(1.0, 0.25 + 0.75 * itemFrac))
                                    VStack(spacing: 0) {
                                        Spacer(minLength: 0)
                                        LinearGradient(
                                            colors: [
                                                Color.clear,
                                                aura.gradientStops.last ?? .clear
                                            ],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                        .frame(height: fillH)
                                    }
                                }
                            }
                        }
                    }
                    .clipShape(cardShape)
                    .overlay(
                        cardShape.strokeBorder(
                            LinearGradient(
                                colors: [
                                    isNextRecommended ? t.accent.opacity(0.65) : Color.white.opacity(isDark ? 0.20 : 0.72),
                                    isNextRecommended ? t.accent.opacity(0.35) : aura.borderTint
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: (clampedCount > 0 || isNextRecommended) ? 1.2 : 0.8
                        )
                    )
                    .shadow(
                        color: (clampedCount > 0 ? aura.activeTint : Color.black).opacity(isDark ? 0.18 : 0.06),
                        radius: isPulsing ? 16 : 10,
                        x: 0,
                        y: 4
                    )
                    .scaleEffect(isPulsing ? 0.982 : 1.0)
                    .animation(kenyalLiquidSpring, value: clampedCount)
                    .animation(kenyalLiquidSpring, value: isPulsing)
                    .contentShape(cardShape)
                    .id("adhkar-card-\(entry.id)")
                    .onTapGesture {
                        triggerDhikrCardTap(entry: entry, allItems: items, scrollProxy: scrollProxy)
                    }
                }
            }
        }
    }

    private func quranicDuaList(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let arabSize = max(25, min(35, store.arabicFontSize - 1))
        let transSize = max(14.0, min(18.0, store.translationFontSize))
        let useTranslated = store.isTranslationOnlyActive
        let isDark = isDarkResolved

        return LazyVStack(spacing: 12) {
            ForEach(Array(QuranDailyMuslimLibrary.quranicDuas.enumerated()), id: \.element.id) { idx, ref in
                if let s = repository.surah(ref.surah),
                   let a = repository.ayah(surah: ref.surah, ayah: ref.ayah) {
                    let sTitle = s.displayTitle(for: lang, translationOnly: useTranslated)
                    let isRead = store.quranicDuaCompletedToday.contains(ref.id)
                    let aura = dhikrTapPalette(count: isRead ? 1 : 0, target: 1, tokens: t, isDark: isDark)
                    let cardShape = RoundedRectangle(cornerRadius: 22, style: .continuous)

                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .center, spacing: 8) {
                            ZStack {
                                Circle().fill(aura.badgeFill)
                                if isRead {
                                    QuranRoundedIcon(glyph: .checkMark, size: 9.5, strokeWidth: 2.3)
                                        .foregroundStyle(aura.badgeInk)
                                } else {
                                    Text("\(idx + 1)")
                                        .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                                        .foregroundStyle(aura.badgeInk)
                                }
                            }
                            .frame(width: 25, height: 25)

                            Text(ref.label(for: lang))
                                .font(.system(size: 15, weight: .semibold))
                                .tracking(-0.2)
                                .foregroundStyle(aura.primaryInk)
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            Button {
                                QuranHaptics.light()
                                store.openSurah(s.number, ayah: a.number, page: a.page)
                            } label: {
                                HStack(spacing: 3) {
                                    Text("\(s.number):\(a.number)")
                                        .font(.system(size: 11, weight: .bold).monospacedDigit())
                                    Image(systemName: "arrow.up.right")
                                        .font(.system(size: 8.5, weight: .bold))
                                }
                                .foregroundStyle(aura.badgeInk)
                                .padding(.horizontal, 9.5)
                                .frame(height: 24)
                                .background(aura.badgeFill, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }

                        if store.showArabic {
                            QuranArabicText(
                                text: a.arabic,
                                font: store.arabicFontChoice.swiftUIFont(size: arabSize),
                                color: aura.primaryInk,
                                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 12)
                            )
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.vertical, 2)
                            .frame(maxWidth: .infinity)
                        }

                        Text(a.translation(for: lang))
                            .font(.system(size: transSize, weight: .regular))
                            .foregroundStyle(aura.secondaryInk)
                            .lineSpacing(4.8)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Divider().overlay(aura.borderTint.opacity(0.65))

                        HStack(alignment: .center, spacing: 8) {
                            Text("\(sTitle) · \(s.number):\(a.number)")
                                .font(.system(size: 12, weight: .medium).monospacedDigit())
                                .foregroundStyle(aura.secondaryInk)

                            Spacer()

                            Button {
                                QuranHaptics.selection()
                                UIPasteboard.general.string = "\(a.arabic)\n\n\(a.translation(for: lang))\n(QS. \(s.name) \(s.number):\(a.number))"
                                store.showToast(
                                    L.m(lang, en: "Du'a copied", id: "Doa disalin", nl: "Du'a gekopieerd", fr: "Du'a copiée", de: "Du'a kopiert", zh: "已复制祈祷词", ja: "祈りをコピーしました")
                                )
                            } label: {
                                Image(systemName: "doc.on.doc")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(aura.badgeInk)
                                    .frame(width: 32, height: 32)
                                    .background(aura.badgeFill, in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                QuranHaptics.selection()
                                withAnimation(kenyalLiquidSpring) {
                                    if isRead {
                                        store.quranicDuaCompletedToday.remove(ref.id)
                                    } else {
                                        store.quranicDuaCompletedToday.insert(ref.id)
                                    }
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    if isRead {
                                        QuranRoundedIcon(glyph: .checkMark, size: 9.5, strokeWidth: 2.2)
                                    }
                                    Text(
                                        isRead
                                            ? L.doneLabel(lang)
                                            : L.m(lang, en: "Mark Read", id: "Tandai", nl: "Gelezen", fr: "Lu", de: "Gelesen", zh: "已读", ja: "読了")
                                    )
                                    .font(.system(size: 12, weight: .bold))
                                }
                                .foregroundStyle(aura.badgeInk)
                                .padding(.horizontal, 13)
                                .frame(height: 32)
                                .background(aura.badgeFill, in: Capsule(style: .continuous))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(isRead ? Color.clear : aura.borderTint, lineWidth: 0.8)
                                )
                            }
                            .quranLiquidPress(intensity: 1.2)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 16)
                    .background {
                        ZStack {
                            cardShape.fill(t.elevatedSurface)
                            if isRead {
                                cardShape.fill(
                                    LinearGradient(
                                        colors: aura.gradientStops,
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                            }
                        }
                    }
                    .clipShape(cardShape)
                    .overlay(
                        cardShape.strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(isDark ? 0.20 : 0.72), aura.borderTint],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: isRead ? 1.15 : 0.8
                        )
                    )
                    .contentShape(cardShape)
                    .onTapGesture {
                        QuranHaptics.selection()
                        withAnimation(kenyalLiquidSpring) {
                            if isRead {
                                store.quranicDuaCompletedToday.remove(ref.id)
                            } else {
                                store.quranicDuaCompletedToday.insert(ref.id)
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Photorealistic Refractive Water Ripples Emanating Outward From the Circular Tasbih Counter Button (0% Idle CPU!)

private struct TasbihWaveImpulse: Identifiable, Equatable, Sendable {
    let id = UUID()
    let startTime: TimeInterval
    let tint: Color
    let phaseSeed: Double
}

private struct TasbihRadialWaterRippleField: View {
    let impulses: [TasbihWaveImpulse]
    let origin: CGPoint
    let buttonRadius: CGFloat
    let isDark: Bool

    nonisolated fileprivate static let waveLifetime: Double = 1.85

    /// Renders a single physically-grounded 3D refractive water swell annulus using pure GPU multi-stop RadialGradient:
    /// clear -> subtle inner optical shadow trough -> translucent tinted water swell -> luminous specular caustic crest -> wide feathered forward slope -> clear.
    nonisolated private static func drawRefractiveWaterCrest(
        ctx: inout GraphicsContext,
        center: CGPoint,
        crestRadius: CGFloat,
        halfThickness: CGFloat,
        tint: Color,
        strength: Double,
        isDark: Bool,
        causticGain: Double
    ) {
        guard strength > 0.003, halfThickness > 2.0 else { return }
        let innerR = max(4.0, crestRadius - halfThickness * 1.15)
        let outerR = crestRadius + halfThickness * 1.25
        guard outerR > innerR + 2.0 else { return }

        let boundRect = CGRect(
            x: center.x - outerR,
            y: center.y - outerR,
            width: outerR * 2.0,
            height: outerR * 2.0
        )
        let troughAlpha = (isDark ? 0.19 : 0.055) * strength
        let bodyAlpha = (isDark ? 0.22 : 0.145) * strength
        let crestTintAlpha = (isDark ? 0.34 : 0.24) * strength * causticGain
        let forwardSlopeAlpha = (isDark ? 0.10 : 0.068) * strength

        // 1. Refractive water body & inner optical shadow trough
        ctx.fill(
            Path(ellipseIn: boundRect),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: .clear, location: 0.0),
                    .init(color: Color.black.opacity(troughAlpha), location: 0.22),
                    .init(color: tint.opacity(bodyAlpha), location: 0.44),
                    .init(color: tint.opacity(crestTintAlpha), location: 0.58),
                    .init(color: tint.opacity(forwardSlopeAlpha), location: 0.78),
                    .init(color: .clear, location: 1.0)
                ]),
                center: center,
                startRadius: innerR,
                endRadius: outerR
            )
        )

        // 2. Top-lit natural water surface specular caustic sheen (slightly shifted toward overhead ambient light)
        let specularAlpha = (isDark ? 0.18 : 0.32) * strength * causticGain
        guard specularAlpha > 0.004 else { return }
        let specInner = max(4.0, crestRadius - halfThickness * 0.42)
        let specOuter = crestRadius + halfThickness * 0.48
        let lightCenter = CGPoint(x: center.x, y: center.y - 2.2)
        let specRect = CGRect(
            x: lightCenter.x - specOuter,
            y: lightCenter.y - specOuter,
            width: specOuter * 2.0,
            height: specOuter * 2.0
        )
        ctx.fill(
            Path(ellipseIn: specRect),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: .clear, location: 0.0),
                    .init(color: Color.white.opacity(specularAlpha * 0.45), location: 0.36),
                    .init(color: Color.white.opacity(specularAlpha), location: 0.54),
                    .init(color: tint.opacity(specularAlpha * 0.35), location: 0.74),
                    .init(color: .clear, location: 1.0)
                ]),
                center: lightCenter,
                startRadius: specInner,
                endRadius: specOuter
            )
        )
    }

    var body: some View {
        TimelineView(.animation(paused: impulses.isEmpty)) { timeline in
            let now = timeline.date.timeIntervalSinceReferenceDate
            let activeImpulses = impulses
            let startR = max(58.0, buttonRadius - 6.0)
            let dark = isDark
            let fixedOrigin = origin
            let lifetime = Self.waveLifetime

            Canvas { ctx, size in
                let center = (fixedOrigin.x > 1 && fixedOrigin.y > 1)
                    ? fixedOrigin
                    : CGPoint(x: size.width * 0.5, y: size.height * 0.56)
                let maxTravel = max(230.0, hypot(size.width, size.height) * 0.54)

                for impulse in activeImpulses {
                    let age = now - impulse.startTime
                    guard age >= 0 && age < lifetime else { continue }
                    let u = age / lifetime

                    // Smooth natural capillary-gravity envelope: gentle emergence from button rim -> long fluid glide -> silky vanish
                    let birth = min(1.0, u / 0.09)
                    let birthSmooth = birth * birth * (3.0 - 2.0 * birth)
                    let fade = pow(max(0.0, 1.0 - u), 1.55)
                    let strength = birthSmooth * fade
                    guard strength > 0.003 else { continue }

                    // Subtle sub-surface water displacement glow right around the circular button edge at impact
                    if u < 0.42 {
                        let rimProg = u / 0.42
                        let rimAlpha = (1.0 - rimProg) * (1.0 - rimProg) * (dark ? 0.20 : 0.14) * birthSmooth
                        let rimOuter = startR + 34.0 + CGFloat(rimProg) * 26.0
                        let rimInner = max(12.0, startR - 14.0)
                        let rimRect = CGRect(x: center.x - rimOuter, y: center.y - rimOuter, width: rimOuter * 2, height: rimOuter * 2)
                        ctx.fill(
                            Path(ellipseIn: rimRect),
                            with: .radialGradient(
                                Gradient(stops: [
                                    .init(color: .clear, location: 0.0),
                                    .init(color: impulse.tint.opacity(rimAlpha), location: 0.42),
                                    .init(color: .clear, location: 1.0)
                                ]),
                                center: center,
                                startRadius: rimInner,
                                endRadius: rimOuter
                            )
                        )
                    }

                    // Dispersive physical pond wave packet:
                    // 1) Primary leading gravity-capillary swell (broadest, fastest)
                    let primaryDispersion = CGFloat(pow(u, 0.68))
                    let primaryR = startR + maxTravel * primaryDispersion
                    let primaryHalfW = CGFloat(22.0 + 26.0 * u)
                    Self.drawRefractiveWaterCrest(
                        ctx: &ctx,
                        center: center,
                        crestRadius: primaryR,
                        halfThickness: primaryHalfW,
                        tint: impulse.tint,
                        strength: strength,
                        isDark: dark,
                        causticGain: 1.0
                    )

                    // 2) Secondary trailing water wake swell (follows naturally behind primary crest)
                    if u > 0.08 {
                        let u2 = (u - 0.08) / 0.92
                        let wake1Fade = pow(max(0.0, 1.0 - u2), 1.65)
                        let r2 = startR + maxTravel * 0.80 * CGFloat(pow(u2, 0.72))
                        let halfW2 = CGFloat(15.0 + 18.0 * u2)
                        Self.drawRefractiveWaterCrest(
                            ctx: &ctx,
                            center: center,
                            crestRadius: r2,
                            halfThickness: halfW2,
                            tint: impulse.tint,
                            strength: birthSmooth * wake1Fade * 0.68,
                            isDark: dark,
                            causticGain: 0.82
                        )
                    }

                    // 3) Tertiary fine inner capillary ripple (delicate calm-pond ring trailing closest to the dial)
                    if u > 0.17 {
                        let u3 = (u - 0.17) / 0.83
                        let wake2Fade = pow(max(0.0, 1.0 - u3), 1.80)
                        let r3 = startR + maxTravel * 0.60 * CGFloat(pow(u3, 0.76))
                        let halfW3 = CGFloat(10.5 + 12.5 * u3)
                        Self.drawRefractiveWaterCrest(
                            ctx: &ctx,
                            center: center,
                            crestRadius: r3,
                            halfThickness: halfW3,
                            tint: impulse.tint,
                            strength: birthSmooth * wake2Fade * 0.44,
                            isDark: dark,
                            causticGain: 0.66
                        )
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Native Liquid Glass Tasbih Drawer with iOS Cylindrical Wheel Dhikr Scroller & Color-Shifting Dial

struct TasbihWheelDrawerSheet: View {
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.quranDismiss) private var dismiss

    @State private var waveImpulses: [TasbihWaveImpulse] = []
    @State private var wavePruneTask: Task<Void, Never>? = nil
    @State private var domePulse: Bool = false
    @State private var dialCenterInDrawer: CGPoint = .zero
    @Namespace private var tasbihCycleNamespace

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var kenyalLiquidSpring: Animation {
        .interpolatingSpring(mass: 0.46, stiffness: 300, damping: 18.0)
    }

    struct TasbihPhraseOption: Identifiable {
        let id: Int
        let arabic: String
        let latin: String
        let meaning: AdhkarLocalizedText
    }

    static let phrases: [TasbihPhraseOption] = [
        TasbihPhraseOption(id: 0, arabic: "سُبْحَانَ اللَّهِ", latin: "SubhanAllah", meaning: .init(en: "Glory be to Allah", id: "Mahasuci Allah", nl: "Glorie zij aan Allah", fr: "Gloire et pureté à Allah", de: "Preis sei Allah", zh: "赞主超绝万物", ja: "アッラーに栄光あれ")),
        TasbihPhraseOption(id: 1, arabic: "الْحَمْدُ لِلَّهِ", latin: "Alhamdulillah", meaning: .init(en: "All praise is due to Allah", id: "Segala puji bagi Allah", nl: "Alle lof behoort aan Allah", fr: "Toute louange appartient à Allah", de: "Alles Lob gebührt Allah", zh: "一切赞颂全归真主", ja: "すべての称賛はアッラーに")),
        TasbihPhraseOption(id: 2, arabic: "اللَّهُ أَكْبَرُ", latin: "Allahu Akbar", meaning: .init(en: "Allah is the Greatest", id: "Allah Mahabesar", nl: "Allah is de Grootste", fr: "Allah est le Plus Grand", de: "Allah ist der Größte", zh: "真主至大", ja: "アッラーは最も偉大なり")),
        TasbihPhraseOption(id: 3, arabic: "أَسْتَغْفِرُ اللَّهَ", latin: "Astaghfirullah", meaning: .init(en: "I seek forgiveness from Allah", id: "Aku memohon ampun kepada Allah", nl: "Ik vraag Allah om vergeving", fr: "Je demande pardon à Allah", de: "Ich bitte Allah um Vergebung", zh: "我向真主求饶", ja: "アッラーに赦しを求めます")),
        TasbihPhraseOption(id: 4, arabic: "لَا إِلَٰهَ إِلَّا اللَّهُ", latin: "La ilaha illallah", meaning: .init(en: "There is no deity worthy of worship except Allah", id: "Tiada Tuhan selain Allah", nl: "Er is geen god dan Allah", fr: "Nulle divinité sinon Allah", de: "Es gibt keinen Gott außer Allah", zh: "万物非主，唯有真主", ja: "アッラーの他に神はなし")),
        TasbihPhraseOption(id: 5, arabic: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", latin: "SubhanAllahi wa bihamdih", meaning: .init(en: "Glory be to Allah and praise be to Him", id: "Mahasuci Allah dan segala puji bagi-Nya", nl: "Glorie en lof zij aan Allah", fr: "Gloire et louange à Allah", de: "Preis und Lob sei Allah", zh: "赞主超绝，一切赞颂归于他", ja: "アッラーに栄光と称賛あれ")),
        TasbihPhraseOption(id: 6, arabic: "سُبْحَانَ اللَّهِ الْعَظِيمِ", latin: "SubhanAllahil 'Azhim", meaning: .init(en: "Glory be to Allah, the Most Supreme", id: "Mahasuci Allah Yang Maha Agung", nl: "Glorie zij aan Allah, de Almachtige", fr: "Gloire à Allah, l’Immense", de: "Preis sei Allah, dem Allgewaltigen", zh: "赞颂伟大的真主超绝万物", ja: "至大なるアッラーに栄光あれ")),
        TasbihPhraseOption(id: 7, arabic: "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ", latin: "La hawla wa la quwwata illa billah", meaning: .init(en: "There is no power nor strength except by Allah", id: "Tiada daya dan kekuatan kecuali dengan pertolongan Allah", nl: "Geen macht of kracht behalve bij Allah", fr: "Il n’y a de force ni de puissance qu’en Allah", de: "Keine Macht und Kraft außer durch Allah", zh: "唯有仰赖真主，方有能力与力量", ja: "アッラーによる以外に力も 능력もなし")),
        TasbihPhraseOption(id: 8, arabic: "اللَّهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ", latin: "Allahumma salli 'ala Muhammad", meaning: .init(en: "O Allah, send blessings upon Prophet Muhammad", id: "Ya Allah, limpahkanlah shalawat kepada Nabi Muhammad", nl: "O Allah, zegen Profeet Mohammed", fr: "Ô Allah, bénis le Prophète Mohammed", de: "O Allah, segne den Propheten Muhammad", zh: "主啊，求你赐福先知穆罕默德", ja: "アッラーよ、預言者ムハンマドに祝福を")),
        TasbihPhraseOption(id: 9, arabic: "حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ", latin: "Hasbunallahu wa ni'mal wakil", meaning: .init(en: "Sufficient for us is Allah, and He is the best Disposer of affairs", id: "Cukuplah Allah menjadi Penolong kami dan sebaik-baik Pelindung", nl: "Allah volstaat voor ons, de beste Beschermer", fr: "Allah nous suffit, Il est notre meilleur garant", de: "Allah genügt uns, der beste Sachwalter", zh: "真主是使我们满足的，他是优美的监护者", ja: "アッラーだけで十分であり、最良の保護者である"))
    ]

    private func dynamicDialTint(tokens t: QuranThemeTokens, isDark: Bool, count: Int, completedJustNow: Bool) -> Color {
        if completedJustNow { return t.softGold }
        switch count % 4 {
        case 0: return t.accent
        case 1: return isDark ? Color(red: 0.34, green: 0.84, blue: 0.66) : Color(red: 0.11, green: 0.54, blue: 0.41)
        case 2: return t.softGold
        default: return isDark ? Color(red: 0.50, green: 0.76, blue: 0.98) : Color(red: 0.16, green: 0.46, blue: 0.74)
        }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isDark = isDarkResolved
        let isAutoWirid = store.tasbihAutoWiridEnabled
        let effectiveCycle: Int = {
            guard isAutoWirid else { return max(1, store.tasbihCycle) }
            let mod100 = store.tasbihCount % 100
            return (mod100 == 99 || (store.tasbihCount > 0 && mod100 == 0)) ? 1 : 33
        }()
        let inCycleRaw: Int = {
            guard isAutoWirid else { return store.tasbihCount % effectiveCycle }
            let mod100 = store.tasbihCount % 100
            if store.tasbihCount > 0 && mod100 == 0 { return 0 }
            if mod100 == 99 { return 0 }
            return mod100 % 33
        }()
        let completedCycleJustNow: Bool = {
            guard store.tasbihCount > 0 else { return false }
            if isAutoWirid {
                let mod100 = store.tasbihCount % 100
                return mod100 == 33 || mod100 == 66 || mod100 == 99 || mod100 == 0
            }
            return inCycleRaw == 0
        }()
        let inCycleDisplay: Int = {
            if isAutoWirid {
                let mod100 = store.tasbihCount % 100
                if store.tasbihCount > 0 && mod100 == 0 { return 1 }
                if mod100 == 33 || mod100 == 66 || mod100 == 99 { return 33 }
                return mod100 % 33
            }
            return completedCycleJustNow ? effectiveCycle : inCycleRaw
        }()
        let displayCycleTarget: Int = {
            if isAutoWirid {
                let mod100 = store.tasbihCount % 100
                if store.tasbihCount > 0 && mod100 == 0 { return 1 }
                if mod100 == 99 { return 1 }
                return 33
            }
            return effectiveCycle
        }()
        let displayProgress = completedCycleJustNow ? 1.0 : Double(inCycleDisplay) / Double(max(1, displayCycleTarget))
        let completedRounds = isAutoWirid ? (store.tasbihCount / 100) : (store.tasbihCount / effectiveCycle)
        let clampedIdx = min(Self.phrases.count - 1, max(0, store.tasbihPhraseIndex))
        let activePhrase = Self.phrases[clampedIdx]
        let beadCount = 33
        let litBeads = completedCycleJustNow
            ? beadCount
            : Int((displayProgress * Double(beadCount)).rounded(.up))
        let liveTint = dynamicDialTint(tokens: t, isDark: isDark, count: store.tasbihCount, completedJustNow: completedCycleJustNow)

        QuranAutosizingSheet(prefersFullWhenRich: true) {
            QuranSheetHeader(
                title: L.tasbihTitle(lang),
                subtitle: activePhrase.meaning.value(for: lang),
                onClose: { dismiss() }
            )
        } content: {
            VStack(spacing: 16) {
                // 1. Authentic iOS Cylindrical Time-Wheel Scroller for Selecting Dhikr Phrases!
                VStack(spacing: 8) {
                    if store.showArabic {
                        Text(activePhrase.arabic)
                            .font(store.arabicFontChoice.swiftUIFont(size: 29))
                            .foregroundStyle(t.primaryInk)
                            .multilineTextAlignment(.center)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .padding(.top, 4)
                            .environment(\.layoutDirection, .rightToLeft)
                            .id("wheel-tasbih-ar-\(activePhrase.id)")
                            .transition(.blurReplace)
                            .animation(kenyalLiquidSpring, value: activePhrase.id)
                    }

                    Picker(
                        L.tasbihTitle(lang),
                        selection: Binding(
                            get: { clampedIdx },
                            set: { next in
                                if store.tasbihAutoWiridEnabled {
                                    store.tasbihAutoWiridEnabled = false
                                }
                                store.tasbihPhraseIndex = next
                            }
                        )
                    ) {
                        ForEach(Self.phrases) { item in
                            HStack(spacing: 8) {
                                Text(item.latin)
                                    .font(.system(size: 14.5, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                    .lineLimit(1)
                            }
                            .tag(item.id)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 112)
                    .clipped()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .quranEditorialSurface(cornerRadius: 22)

                // 2. Tactile 33-Bead Color-Shifting Liquid Glass Subhah Dial + Outward-Radiating Water-Wave Ripples From Counter Circle!
                ZStack {
                    Canvas { ctx, sz in
                        let cx = sz.width * 0.5
                        let cy = sz.height * 0.5
                        let ringR = min(sz.width, sz.height) * 0.455

                        let threadRect = CGRect(x: cx - ringR, y: cy - ringR, width: ringR * 2, height: ringR * 2)
                        ctx.stroke(
                            Path(ellipseIn: threadRect),
                            with: .color(t.hairline.opacity(0.55)),
                            lineWidth: 0.9
                        )

                        for i in 0..<beadCount {
                            let angle = -Double.pi / 2.0 + (2.0 * Double.pi * Double(i) / Double(beadCount))
                            let bx = cx + CGFloat(cos(angle)) * ringR
                            let by = cy + CGFloat(sin(angle)) * ringR
                            let isImame = (i == 0)
                            let isLit = (i < litBeads)
                            let isCurrentHead = (litBeads > 0 && i == min(beadCount - 1, litBeads - 1))

                            let r: CGFloat = isCurrentHead ? 5.2 : (isImame ? 4.4 : (isLit ? 3.8 : 3.0))
                            let beadRect = CGRect(x: bx - r, y: by - r, width: r * 2, height: r * 2)

                            if isCurrentHead {
                                let haloR = r + 3.0
                                ctx.fill(
                                    Path(ellipseIn: CGRect(x: bx - haloR, y: by - haloR, width: haloR * 2, height: haloR * 2)),
                                    with: .color(liveTint.opacity(0.24))
                                )
                            }

                            let fillColor: Color = {
                                if isLit {
                                    return isImame && completedCycleJustNow ? t.softGold : liveTint
                                }
                                return isImame
                                    ? t.softGold.opacity(isDark ? 0.50 : 0.42)
                                    : t.strongHairline.opacity(isDark ? 0.48 : 0.55)
                            }()

                            ctx.fill(Path(ellipseIn: beadRect), with: .color(fillColor))
                        }
                    }
                    .frame(width: 244, height: 244)
                    .allowsHitTesting(false)

                    Button {
                        triggerTasbihTap(cycle: effectiveCycle, isAutoWirid: isAutoWirid, liveTint: liveTint)
                    } label: {
                        ZStack {
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [
                                            liveTint.opacity(isDark ? 0.22 : 0.13),
                                            t.elevatedSurface.opacity(isDark ? 0.88 : 0.95)
                                        ],
                                        center: .top,
                                        startRadius: 6,
                                        endRadius: 150
                                    )
                                )
                                .frame(width: 184, height: 184)
                                .quranGlassOrb(interactive: true)
                                .shadow(
                                    color: liveTint.opacity(isDark ? 0.20 : 0.10),
                                    radius: 16,
                                    x: 0,
                                    y: 6
                                )

                            Circle()
                                .trim(from: 0, to: max(0.001, displayProgress))
                                .stroke(
                                    LinearGradient(
                                        colors: [liveTint, completedCycleJustNow ? t.softGold : t.accent],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    style: StrokeStyle(lineWidth: 3.2, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90))
                                .frame(width: 172, height: 172)
                                .animation(kenyalLiquidSpring, value: displayProgress)

                            VStack(spacing: 4) {
                                Text("\(store.tasbihCount)")
                                    .font(.system(size: 46, weight: .bold).monospacedDigit())
                                    .tracking(-1.3)
                                    .foregroundStyle(t.primaryInk)
                                    .contentTransition(.numericText())

                                HStack(spacing: 4) {
                                    Text(
                                        isAutoWirid
                                            ? "\(store.tasbihCount % 100 == 0 && store.tasbihCount > 0 ? 100 : store.tasbihCount % 100)/100"
                                            : "\(inCycleDisplay)/\(displayCycleTarget)"
                                    )
                                    .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                                    .foregroundStyle(liveTint)

                                    if completedRounds > 0 {
                                        Text("· \(completedRounds)×")
                                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(t.softGold)
                                    }
                                }
                                .padding(.horizontal, 10)
                                .frame(height: 22)
                                .background(liveTint.opacity(isDark ? 0.18 : 0.11), in: Capsule())
                            }
                        }
                        .scaleEffect(domePulse ? 0.955 : 1.0)
                        .animation(kenyalLiquidSpring, value: liveTint)
                        .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .onGeometryChange(for: CGPoint.self) { proxy in
                        let rect = proxy.frame(in: .named("quranDrawerCardSpace"))
                        return CGPoint(x: rect.midX, y: rect.midY)
                    } action: { nextCenter in
                        if hypot(nextCenter.x - dialCenterInDrawer.x, nextCenter.y - dialCenterInDrawer.y) > 1.0 {
                            dialCenterInDrawer = nextCenter
                        }
                    }
                }
                .frame(maxWidth: .infinity)

                // 3. Cycle Target (+ Smart Wirid 33×3+1 Auto-Sequence) & Undo / Reset Liquid Glass Controls
                HStack(spacing: 8) {
                    QuranSegmentedPillTrack {
                        let wiridActive = store.tasbihAutoWiridEnabled
                        Button {
                            QuranHaptics.selection()
                            withAnimation(kenyalLiquidSpring) {
                                store.tasbihAutoWiridEnabled = true
                                store.tasbihCount = 0
                                store.tasbihPhraseIndex = 0
                            }
                        } label: {
                            Text(L.m(lang, en: "Wirid", id: "Wirid", nl: "Wirid", fr: "Wirid", de: "Wirid", zh: "拜后赞", ja: "ウィルド"))
                                .font(.system(size: 12, weight: wiridActive ? .semibold : .medium))
                                .foregroundStyle(wiridActive ? t.primaryInk : t.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .modifier(ActiveGlassPillModifier(isActive: wiridActive, id: "tasbihDrawerCyclePill", namespace: tasbihCycleNamespace))
                        }
                        .buttonStyle(.plain)

                        ForEach([33, 99], id: \.self) { target in
                            let active = (!store.tasbihAutoWiridEnabled && store.tasbihCycle == target)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(kenyalLiquidSpring) {
                                    store.tasbihAutoWiridEnabled = false
                                    store.tasbihCycle = target
                                }
                            } label: {
                                Text("\(target)×")
                                    .font(.system(size: 12, weight: active ? .semibold : .medium).monospacedDigit())
                                    .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 34)
                                    .modifier(ActiveGlassPillModifier(isActive: active, id: "tasbihDrawerCyclePill", namespace: tasbihCycleNamespace))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if store.tasbihCount > 0 {
                        Button {
                            QuranHaptics.selection()
                            withAnimation(kenyalLiquidSpring) {
                                let prev = max(0, store.tasbihCount - 1)
                                store.tasbihCount = prev
                                if store.tasbihAutoWiridEnabled {
                                    syncAutoWiridPhrase(forCount: prev)
                                }
                            }
                        } label: {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .frame(width: 38, height: 38)
                                .contentShape(Circle())
                                .quranGlassOrb(interactive: true)
                        }
                        .quranLiquidPress(intensity: 1.2)
                        .transition(QuranTransition.microPop)
                    }

                    Button {
                        guard store.tasbihCount > 0 else { return }
                        QuranHaptics.light()
                        withAnimation(kenyalLiquidSpring) {
                            store.tasbihCount = 0
                            if store.tasbihAutoWiridEnabled {
                                store.tasbihPhraseIndex = 0
                            }
                        }
                    } label: {
                        Text(L.resetLabel(lang))
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(store.tasbihCount > 0 ? t.primaryInk : t.secondaryInk.opacity(0.45))
                            .padding(.horizontal, 14)
                            .frame(height: 38)
                            .contentShape(Capsule())
                            .quranGlassCapsule(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .disabled(store.tasbihCount == 0)
                }
                .animation(kenyalLiquidSpring, value: store.tasbihCount > 0)
            }
            .padding(.horizontal, 20)
            .padding(.top, 2)
            .padding(.bottom, 10)
        } backdrop: {
            TasbihRadialWaterRippleField(
                impulses: waveImpulses,
                origin: dialCenterInDrawer,
                buttonRadius: 92,
                isDark: isDark
            )
        }
        .onDisappear {
            wavePruneTask?.cancel()
            waveImpulses.removeAll()
        }
    }

    private func syncAutoWiridPhrase(forCount count: Int) {
        let mod100 = count % 100
        let targetIdx: Int
        if mod100 < 33 {
            targetIdx = 0 // SubhanAllah
        } else if mod100 < 66 {
            targetIdx = 1 // Alhamdulillah
        } else if mod100 < 99 {
            targetIdx = 2 // Allahu Akbar
        } else {
            targetIdx = 4 // La ilaha illallah (100th completion)
        }
        if store.tasbihPhraseIndex != targetIdx {
            store.tasbihPhraseIndex = targetIdx
        }
    }

    private func triggerTasbihTap(cycle: Int, isAutoWirid: Bool, liveTint: Color) {
        let next = store.tasbihCount + 1
        let nextTint = dynamicDialTint(tokens: theme.tokens, isDark: isDarkResolved, count: next, completedJustNow: isAutoWirid ? (next % 100 == 0) : (next % cycle == 0))
        withAnimation(kenyalLiquidSpring) {
            store.tasbihCount = next
            if isAutoWirid {
                syncAutoWiridPhrase(forCount: next)
            }
            domePulse = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) {
            withAnimation(.interpolatingSpring(mass: 0.42, stiffness: 340, damping: 16.0)) {
                domePulse = false
            }
        }
        if isAutoWirid {
            let mod = next % 100
            if mod == 33 || mod == 66 || mod == 99 || mod == 0 {
                QuranHaptics.tasbihCycleMilestone(isFullHundred: mod == 0)
            } else {
                QuranHaptics.tasbihBeadClick()
            }
        } else if next % cycle == 0 {
            QuranHaptics.tasbihCycleMilestone(isFullHundred: cycle >= 99)
        } else {
            QuranHaptics.tasbihBeadClick()
        }

        // Spawn photorealistic concentric pond water ripples radiating outward from the circular Tasbih counter button (auto-pruned -> 0% idle CPU!)
        let lifetime = TasbihRadialWaterRippleField.waveLifetime
        let now = Date.timeIntervalSinceReferenceDate
        waveImpulses.removeAll { (now - $0.startTime) >= lifetime }
        if waveImpulses.count >= 5 {
            waveImpulses.removeFirst(waveImpulses.count - 4)
        }
        waveImpulses.append(
            TasbihWaveImpulse(
                startTime: now,
                tint: nextTint,
                phaseSeed: Double(next) * 1.17
            )
        )
        wavePruneTask?.cancel()
        wavePruneTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_950_000_000)
            guard !Task.isCancelled else { return }
            let cutoff = Date.timeIntervalSinceReferenceDate
            waveImpulses.removeAll { (cutoff - $0.startTime) >= lifetime }
        }
    }
}
