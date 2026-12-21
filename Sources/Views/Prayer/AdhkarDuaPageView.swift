import SwiftUI

// MARK: - Serene Minimalist Native iOS 26 / 27 Liquid Glass Adhkar, Qur'anic Du'a & Tactile Tasbih Page

struct AdhkarDuaPageView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.dismiss) private var dismiss

    @State private var category: AdhkarCategory = .morning
    @State private var showTasbihMode: Bool = false
    @State private var didSeedInitialCategory: Bool = false
    @State private var tapRippleScale: CGFloat = 0.86
    @State private var tapRippleOpacity: Double = 0.0
    @State private var domePulse: Bool = false
    @Namespace private var adhkarCategoryNamespace
    @Namespace private var tasbihPhraseNamespace
    @Namespace private var tasbihCycleNamespace

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private var kenyalLiquidSpring: Animation {
        .interpolatingSpring(mass: 0.48, stiffness: 295, damping: 18.2)
    }

    private struct TasbihPhraseOption: Identifiable {
        let id: Int
        let arabic: String
        let latin: String
        let meaning: AdhkarLocalizedText
    }

    private static let tasbihPhrases: [TasbihPhraseOption] = [
        TasbihPhraseOption(id: 0, arabic: "سُبْحَانَ اللَّهِ", latin: "SubhanAllah", meaning: .init(en: "Glory be to Allah", id: "Mahasuci Allah", nl: "Glorie zij aan Allah", fr: "Gloire et pureté à Allah", de: "Preis sei Allah", zh: "赞主超绝万物", ja: "アッラーに栄光あれ")),
        TasbihPhraseOption(id: 1, arabic: "الْحَمْدُ لِلَّهِ", latin: "Alhamdulillah", meaning: .init(en: "All praise is due to Allah", id: "Segala puji bagi Allah", nl: "Alle lof behoort aan Allah", fr: "Toute louange appartient à Allah", de: "Alles Lob gebührt Allah", zh: "一切赞颂全归真主", ja: "すべての称賛はアッラーに")),
        TasbihPhraseOption(id: 2, arabic: "اللَّهُ أَكْبَرُ", latin: "Allahu Akbar", meaning: .init(en: "Allah is the Greatest", id: "Allah Mahabesar", nl: "Allah is de Grootste", fr: "Allah est le Plus Grand", de: "Allah ist der Größte", zh: "真主至大", ja: "アッラーは最も偉大なり")),
        TasbihPhraseOption(id: 3, arabic: "أَسْتَغْفِرُ اللَّهَ", latin: "Astaghfirullah", meaning: .init(en: "I seek forgiveness from Allah", id: "Aku memohon ampun kepada Allah", nl: "Ik vraag Allah om vergeving", fr: "Je demande pardon à Allah", de: "Ich bitte Allah um Vergebung", zh: "我向真主求饶", ja: "アッラーに赦しを求めます")),
        TasbihPhraseOption(id: 4, arabic: "لَا إِلَٰهَ إِلَّا اللَّهُ", latin: "La ilaha illallah", meaning: .init(en: "There is no deity worthy of worship except Allah", id: "Tiada Tuhan selain Allah", nl: "Er is geen god dan Allah", fr: "Nulle divinité n’est digne d’adoration sinon Allah", de: "Es gibt keinen Gott außer Allah", zh: "万物非主，唯有真主", ja: "アッラーの他に崇拝に値する神はなし"))
    ]

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    if showTasbihMode {
                        tasbihWorkspace(tokens: t, lang: lang)
                            .transition(
                                .asymmetric(
                                    insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.96)),
                                    removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.97))
                                )
                            )
                    } else {
                        categorySelectorStrip(tokens: t, lang: lang)

                        Group {
                            if category == .quranicDua {
                                quranicDuaList(tokens: t, lang: lang)
                            } else {
                                adhkarCategoryList(tokens: t, lang: lang)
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
                }
                .padding(.horizontal, 18)
                .padding(.top, 62)
                .padding(.bottom, max(68, QuranDeviceMetrics.rawBottomInset + 38))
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
                    .accessibilityLabel(L.m(lang, en: "Back", id: "Kembali", nl: "Terug", fr: "Retour", de: "Zurück", zh: "返回", ja: "戻る"))

                    Text(showTasbihMode ? L.tasbihTitle(lang) : L.m(lang, en: "Adhkar & Du'a", id: "Dzikir & Doa", nl: "Adhkar & Du'a", fr: "Adhkar & Du'a", de: "Adhkar & Du'a", zh: "赞念与祈祷", ja: "ズィクルと祈り"))
                        .id(showTasbihMode ? "hdr-tasbih" : "hdr-adhkar")
                        .font(.system(size: 15, weight: .semibold))
                        .tracking(-0.15)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .transition(.blurReplace)
                        .padding(.horizontal, 15)
                        .frame(height: 40)
                        .quranGlassCapsule(interactive: false)

                    Spacer(minLength: 4)

                    Button {
                        QuranHaptics.selection()
                        withAnimation(kenyalLiquidSpring) {
                            showTasbihMode.toggle()
                        }
                    } label: {
                        HStack(spacing: 6) {
                            if showTasbihMode {
                                QuranMushafModeIcon(size: 14, strokeWidth: 1.72)
                            } else {
                                QuranAdhkarBeadsIcon(size: 14.5, strokeWidth: 1.72)
                            }
                            Text(showTasbihMode ? L.adhkarTitle(lang) : L.tasbihTitle(lang))
                                .font(.system(size: 13, weight: .semibold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(t.accent)
                        .padding(.horizontal, 14)
                        .frame(height: 40)
                        .contentShape(Capsule())
                        .quranGlassCapsule(interactive: true)
                    }
                    .quranLiquidPress(intensity: 1.18)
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

    private func adhkarCategoryList(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let items = QuranDailyMuslimLibrary.entries(for: category)
        let doneTotal = items.filter { (store.adhkarCountsToday[$0.id] ?? 0) >= $0.targetCount }.count
        let anyCounted = items.contains { (store.adhkarCountsToday[$0.id] ?? 0) > 0 }
        let frac = items.isEmpty ? 0.0 : Double(doneTotal) / Double(items.count)
        let arabSize = max(25, min(35, store.arabicFontSize - 1))
        let transSize = max(14.0, min(18.0, store.translationFontSize))

        return VStack(alignment: .leading, spacing: 12) {
            // Minimalist Liquid Glass Progress Strip
            HStack(spacing: 11) {
                Text("\(doneTotal)/\(items.count)")
                    .font(.system(size: 12.5, weight: .bold).monospacedDigit())
                    .foregroundStyle(doneTotal == items.count && !items.isEmpty ? t.accent : t.primaryInk)
                    .contentTransition(.numericText())

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(t.insetSurface)
                        Capsule()
                            .fill(t.accent)
                            .frame(width: max(doneTotal > 0 ? 8 : 0, geo.size.width * frac))
                            .animation(kenyalLiquidSpring, value: frac)
                    }
                }
                .frame(height: 4.5)

                if anyCounted {
                    Button {
                        QuranHaptics.light()
                        withAnimation(kenyalLiquidSpring) {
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
            .frame(height: 38)
            .quranGlassCapsule(interactive: false)

            // Clean, Uncluttered, Effortless-to-Read Editorial Dhikr Cards (Tap Counter or Card to Count!)
            LazyVStack(spacing: 12) {
                ForEach(Array(items.enumerated()), id: \.element.id) { idx, entry in
                    let count = store.adhkarCountsToday[entry.id] ?? 0
                    let clampedCount = min(count, entry.targetCount)
                    let isDone = (count >= entry.targetCount)
                    let itemFrac = Double(clampedCount) / Double(max(1, entry.targetCount))

                    VStack(alignment: .leading, spacing: 14) {
                        // Quiet Header Row
                        HStack(alignment: .center, spacing: 8) {
                            Text("\(idx + 1)")
                                .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                                .foregroundStyle(isDone ? t.primaryButtonLabel : t.accent)
                                .frame(width: 24, height: 24)
                                .background(
                                    isDone ? t.accent : t.accent.opacity(0.12),
                                    in: Circle()
                                )

                            Text(entry.title(for: lang))
                                .font(.system(size: 15, weight: .semibold))
                                .tracking(-0.2)
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            if let sNum = entry.surahNumber, let aNum = entry.ayahNumber {
                                Button {
                                    QuranHaptics.light()
                                    let p = repository.ayah(surah: sNum, ayah: aNum)?.page
                                    store.openSurah(sNum, ayah: aNum, page: p)
                                } label: {
                                    HStack(spacing: 3) {
                                        Text("\(sNum):\(aNum)")
                                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                        Image(systemName: "arrow.up.right")
                                            .font(.system(size: 8.5, weight: .bold))
                                    }
                                    .foregroundStyle(t.accent)
                                    .padding(.horizontal, 9)
                                    .frame(height: 24)
                                    .background(t.accent.opacity(0.10), in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        // Open, Airy Arabic Typography Directly on Card Surface (Zero Nested Grey Box!)
                        if store.showArabic {
                            QuranArabicText(
                                text: entry.arabic,
                                font: store.arabicFontChoice.swiftUIFont(size: arabSize),
                                color: isDone ? t.primaryInk.opacity(0.76) : t.primaryInk,
                                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 12)
                            )
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.vertical, 2)
                            .frame(maxWidth: .infinity)
                        }

                        Text(entry.translation(for: lang))
                            .font(.system(size: transSize, weight: .regular))
                            .foregroundStyle(t.secondaryInk.opacity(0.95))
                            .lineSpacing(4.8)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Divider().overlay(t.hairline.opacity(0.7))

                        // Minimalist Footer: Quiet Source on Left · Kenyal Liquid Glass Counter Pill on Right
                        HStack(alignment: .center, spacing: 10) {
                            Text(entry.source(for: lang))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(t.secondaryInk.opacity(0.75))
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            Button {
                                withAnimation(kenyalLiquidSpring) {
                                    store.incrementAdhkar(id: entry.id, target: entry.targetCount)
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    if isDone {
                                        QuranRoundedIcon(glyph: .checkMark, size: 10, strokeWidth: 2.2)
                                    }
                                    Text(
                                        isDone
                                            ? L.doneLabel(lang)
                                            : "\(clampedCount) / \(entry.targetCount)"
                                    )
                                    .font(.system(size: 12.5, weight: .bold).monospacedDigit())
                                    .contentTransition(.numericText())
                                }
                                .foregroundStyle(isDone ? t.primaryButtonLabel : t.accent)
                                .padding(.horizontal, 14)
                                .frame(height: 34)
                                .background {
                                    GeometryReader { g in
                                        ZStack(alignment: .leading) {
                                            Capsule(style: .continuous)
                                                .fill(isDone ? t.accent : t.accent.opacity(isDarkResolved ? 0.14 : 0.09))
                                            if !isDone && clampedCount > 0 {
                                                Capsule(style: .continuous)
                                                    .fill(t.accent.opacity(isDarkResolved ? 0.24 : 0.18))
                                                    .frame(width: max(12, g.size.width * itemFrac))
                                            }
                                        }
                                    }
                                }
                                .clipShape(Capsule(style: .continuous))
                                .overlay(
                                    Capsule(style: .continuous)
                                        .strokeBorder(isDone ? Color.clear : t.accent.opacity(0.24), lineWidth: 0.8)
                                )
                            }
                            .quranLiquidPress(intensity: 1.28)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 16)
                    .quranEditorialSurface(cornerRadius: 22)
                    .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .onTapGesture {
                        guard !isDone else { return }
                        withAnimation(kenyalLiquidSpring) {
                            store.incrementAdhkar(id: entry.id, target: entry.targetCount)
                        }
                    }
                }
            }
        }
    }

    private func quranicDuaList(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let arabSize = max(25, min(35, store.arabicFontSize - 1))
        let transSize = max(14.0, min(18.0, store.translationFontSize))
        let useTranslated = store.isTranslationOnlyActive

        return LazyVStack(spacing: 12) {
            ForEach(Array(QuranDailyMuslimLibrary.quranicDuas.enumerated()), id: \.element.id) { idx, ref in
                if let s = repository.surah(ref.surah),
                   let a = repository.ayah(surah: ref.surah, ayah: ref.ayah) {
                    let sTitle = s.displayTitle(for: lang, translationOnly: useTranslated)

                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .center, spacing: 8) {
                            Text("\(idx + 1)")
                                .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                                .foregroundStyle(t.accent)
                                .frame(width: 24, height: 24)
                                .background(t.accent.opacity(0.12), in: Circle())

                            Text(ref.label(for: lang))
                                .font(.system(size: 15, weight: .semibold))
                                .tracking(-0.2)
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(2)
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
                            .padding(.vertical, 2)
                            .frame(maxWidth: .infinity)
                        }

                        Text(a.translation(for: lang))
                            .font(.system(size: transSize, weight: .regular))
                            .foregroundStyle(t.secondaryInk.opacity(0.95))
                            .lineSpacing(4.8)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Divider().overlay(t.hairline.opacity(0.7))

                        HStack(alignment: .center) {
                            Text("\(sTitle) · \(s.number):\(a.number)")
                                .font(.system(size: 12, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)

                            Spacer()

                            Button {
                                QuranHaptics.light()
                                store.openSurah(s.number, ayah: a.number, page: a.page)
                            } label: {
                                HStack(spacing: 5) {
                                    Text(L.m(lang, en: "Open Verse", id: "Buka Ayat", nl: "Open vers", fr: "Ouvrir le verset", de: "Vers öffnen", zh: "查看经文", ja: "節を開く"))
                                        .font(.system(size: 12, weight: .semibold))
                                    QuranRoundedIcon(glyph: .chevronRight, size: 9.5, strokeWidth: 2.0)
                                }
                                .foregroundStyle(t.accent)
                                .padding(.horizontal, 13)
                                .frame(height: 32)
                                .contentShape(Capsule())
                                .quranGlassCapsule(prominentTint: t.accent.opacity(0.14), interactive: true)
                            }
                            .quranLiquidPress(intensity: 1.2)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 16)
                    .quranEditorialSurface(cornerRadius: 22)
                }
            }
        }
    }

    private func tasbihWorkspace(tokens t: QuranThemeTokens, lang: AppLanguage) -> some View {
        let cycle = max(1, store.tasbihCycle)
        let inCycleRaw = store.tasbihCount % cycle
        let completedCycleJustNow = (store.tasbihCount > 0 && inCycleRaw == 0)
        let inCycleDisplay = completedCycleJustNow ? cycle : inCycleRaw
        let displayProgress = completedCycleJustNow ? 1.0 : Double(inCycleRaw) / Double(cycle)
        let completedRounds = store.tasbihCount / cycle
        let activePhrase = Self.tasbihPhrases[min(Self.tasbihPhrases.count - 1, max(0, store.tasbihPhraseIndex))]
        let beadCount = 33
        let litBeads = completedCycleJustNow
            ? beadCount
            : Int((displayProgress * Double(beadCount)).rounded(.up))

        return VStack(spacing: 16) {
            // 1. Minimalist Liquid Glass Phrase Stage
            VStack(spacing: 14) {
                QuranScrollablePillTrack(bleedLeading: 2, bleedTrailing: 2, featherWidth: 14) {
                    HStack(spacing: 6) {
                        ForEach(Self.tasbihPhrases) { p in
                            let selected = (store.tasbihPhraseIndex == p.id)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(kenyalLiquidSpring) {
                                    store.tasbihPhraseIndex = p.id
                                }
                            } label: {
                                Text(p.latin)
                                    .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? t.primaryButtonLabel : t.primaryInk.opacity(0.86))
                                    .padding(.horizontal, 13)
                                    .frame(height: 32)
                                    .background {
                                        if selected {
                                            Capsule(style: .continuous)
                                                .fill(t.accent)
                                                .matchedGeometryEffect(id: "tasbihActivePhrasePill", in: tasbihPhraseNamespace)
                                        } else {
                                            Capsule(style: .continuous)
                                                .fill(t.insetSurface)
                                        }
                                    }
                            }
                            .quranLiquidPress(intensity: 1.15)
                        }
                    }
                }

                VStack(spacing: 6) {
                    if store.showArabic {
                        Text(activePhrase.arabic)
                            .font(store.arabicFontChoice.swiftUIFont(size: 33))
                            .foregroundStyle(t.primaryInk)
                            .multilineTextAlignment(.center)
                            .padding(.top, 2)
                            .environment(\.layoutDirection, .rightToLeft)
                            .id("tasbih-ar-\(activePhrase.id)")
                            .transition(.blurReplace)
                    }

                    Text(activePhrase.meaning.value(for: lang))
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(t.secondaryInk)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .id("tasbih-tr-\(activePhrase.id)")
                        .transition(.blurReplace)
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 2)
                .animation(kenyalLiquidSpring, value: activePhrase.id)
            }
            .padding(16)
            .frame(maxWidth: .infinity)
            .quranEditorialSurface(cornerRadius: 24)

            // 2. Tactile 33-Bead Liquid Glass Subhah Dial
            ZStack {
                Circle()
                    .strokeBorder(t.accent.opacity(tapRippleOpacity), lineWidth: 2.0)
                    .frame(width: 246, height: 246)
                    .scaleEffect(tapRippleScale)
                    .allowsHitTesting(false)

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

                        let r: CGFloat = isCurrentHead ? 5.4 : (isImame ? 4.6 : (isLit ? 3.9 : 3.1))
                        let beadRect = CGRect(x: bx - r, y: by - r, width: r * 2, height: r * 2)

                        if isCurrentHead {
                            let haloR = r + 3.2
                            ctx.fill(
                                Path(ellipseIn: CGRect(x: bx - haloR, y: by - haloR, width: haloR * 2, height: haloR * 2)),
                                with: .color(t.accent.opacity(0.20))
                            )
                        }

                        let fillColor: Color = {
                            if isLit {
                                return isImame && completedCycleJustNow ? t.softGold : t.accent
                            }
                            return isImame
                                ? t.softGold.opacity(isDarkResolved ? 0.50 : 0.42)
                                : t.strongHairline.opacity(isDarkResolved ? 0.50 : 0.58)
                        }()

                        ctx.fill(Path(ellipseIn: beadRect), with: .color(fillColor))
                    }
                }
                .frame(width: 258, height: 258)
                .allowsHitTesting(false)

                Button {
                    triggerTasbihTap(cycle: cycle)
                } label: {
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        t.accent.opacity(isDarkResolved ? 0.15 : 0.08),
                                        t.elevatedSurface.opacity(isDarkResolved ? 0.86 : 0.95)
                                    ],
                                    center: .top,
                                    startRadius: 6,
                                    endRadius: 155
                                )
                            )
                            .frame(width: 194, height: 194)
                            .quranGlassOrb(interactive: true)
                            .shadow(
                                color: Color.black.opacity(isDarkResolved ? 0.24 : 0.07),
                                radius: 18,
                                x: 0,
                                y: 8
                            )

                        Circle()
                            .trim(from: 0, to: max(0.001, displayProgress))
                            .stroke(
                                LinearGradient(
                                    colors: [t.accent, completedCycleJustNow ? t.softGold : t.accent.opacity(0.75)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                style: StrokeStyle(lineWidth: 3.0, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .frame(width: 182, height: 182)
                            .animation(kenyalLiquidSpring, value: displayProgress)

                        VStack(spacing: 5) {
                            Text("\(store.tasbihCount)")
                                .font(.system(size: 50, weight: .bold).monospacedDigit())
                                .tracking(-1.4)
                                .foregroundStyle(t.primaryInk)
                                .contentTransition(.numericText())

                            HStack(spacing: 4) {
                                Text("\(inCycleDisplay)/\(cycle)")
                                    .font(.system(size: 11.5, weight: .bold).monospacedDigit())
                                    .foregroundStyle(t.accent)

                                if completedRounds > 0 {
                                    Text("· \(completedRounds)×")
                                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(t.softGold)
                                }
                            }
                            .padding(.horizontal, 10)
                            .frame(height: 22)
                            .background(t.accent.opacity(isDarkResolved ? 0.15 : 0.09), in: Capsule())

                            Text(L.m(lang, en: "Tap", id: "Ketuk", nl: "Tik", fr: "Toucher", de: "Tippen", zh: "轻点计数", ja: "タップ"))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(t.secondaryInk.opacity(0.70))
                        }
                    }
                    .scaleEffect(domePulse ? 0.955 : 1.0)
                    .contentShape(Circle())
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)

            // 3. Cycle Target & Undo / Reset Liquid Glass Controls
            HStack(spacing: 8) {
                QuranSegmentedPillTrack {
                    ForEach([33, 99, 100], id: \.self) { target in
                        let active = (store.tasbihCycle == target)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(kenyalLiquidSpring) {
                                store.tasbihCycle = target
                            }
                        } label: {
                            Text("\(target)×")
                                .font(.system(size: 12.5, weight: active ? .semibold : .medium).monospacedDigit())
                                .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .modifier(ActiveGlassPillModifier(isActive: active, id: "tasbihCyclePill", namespace: tasbihCycleNamespace))
                        }
                        .buttonStyle(.plain)
                    }
                }

                if store.tasbihCount > 0 {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(kenyalLiquidSpring) {
                            store.tasbihCount = max(0, store.tasbihCount - 1)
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
                    .accessibilityLabel(L.m(lang, en: "Undo one", id: "Kurangi satu", nl: "Eén terug", fr: "Annuler un", de: "Eins zurück", zh: "减一", ja: "1つ戻す"))
                }

                Button {
                    guard store.tasbihCount > 0 else { return }
                    QuranHaptics.light()
                    withAnimation(kenyalLiquidSpring) {
                        store.tasbihCount = 0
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
    }

    private func triggerTasbihTap(cycle: Int) {
        let next = store.tasbihCount + 1
        withAnimation(kenyalLiquidSpring) {
            store.tasbihCount = next
            domePulse = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) {
            withAnimation(.interpolatingSpring(mass: 0.42, stiffness: 340, damping: 16.0)) {
                domePulse = false
            }
        }
        if next % cycle == 0 {
            QuranHaptics.success()
        } else {
            QuranHaptics.soft()
        }
        tapRippleScale = 0.84
        tapRippleOpacity = 0.38
        withAnimation(.easeOut(duration: 0.44)) {
            tapRippleScale = 1.08
            tapRippleOpacity = 0.0
        }
    }
}
