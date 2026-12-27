import SwiftUI

// MARK: - Interactive Tadabbur, Thematic Cross-Reference & Mutasyabihat Study Section
// Embeds cleanly inside both `SurahTafsirStudyView` (in-Surah Tafsir page) and `TafsirReaderSheet` (drawer sheet).

struct QuranTadabburInsightsSection: View {
    private enum InsightTab: String, CaseIterable, Identifiable {
        case tadabbur
        case related
        case mutasyabihat

        var id: String { rawValue }
    }

    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @Environment(\.quranTheme) private var theme
    @Namespace private var tabNamespace

    let surah: Surah
    let ayah: Ayah
    let onStudyVerseInPlace: (_ targetSurahNumber: Int, _ targetAyahNumber: Int) -> Void
    let onOpenVerseInMushaf: (_ targetSurahNumber: Int, _ targetAyahNumber: Int, _ page: Int) -> Void

    @State private var selectedTab: InsightTab = .tadabbur
    @State private var snapshot: VerseTadabburSnapshot? = nil
    @State private var expandedLexemeID: String? = nil

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let currentSnap: VerseTadabburSnapshot? = {
            guard let s = snapshot, s.surahNumber == surah.number, s.ayahNumber == ayah.number else { return nil }
            return s
        }()

        VStack(alignment: .leading, spacing: 13) {
            // Segmented Native Pill Bar: [ Tadabbur · Ayat Terkait (N) · Mutasyabihat (N) ]
            tabSelectorBar(snapshot: currentSnap, tokens: t, lang: lang)

            if let snap = currentSnap {
                Group {
                    switch selectedTab {
                    case .tadabbur:
                        tadabburPanel(profile: snap.profile, tokens: t, lang: lang)
                            .transition(.blurReplace)
                    case .related:
                        relatedVersesPanel(links: snap.relatedVerses, tokens: t, lang: lang)
                            .transition(.blurReplace)
                    case .mutasyabihat:
                        mutasyabihatPanel(matches: snap.mutasyabihat, tokens: t, lang: lang)
                            .transition(.blurReplace)
                    }
                }
                .animation(QuranLiquidSpring.islandMorph, value: selectedTab)
            } else {
                HStack(spacing: 10) {
                    ProgressView().controlSize(.small).tint(t.accent)
                    Text(
                        L.m(
                            lang,
                            en: "Mapping verse connections…",
                            id: "Memetakan tadabbur & jaringan ayat…",
                            nl: "Verbanden analyseren…",
                            fr: "Analyse des liens…",
                            de: "Verbindungen werden geladen…",
                            zh: "正在分析经文关联…",
                            ja: "関連節を解析中…"
                        )
                    )
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 26)
                .quranEditorialSurface(cornerRadius: 20)
            }
        }
        .task(id: "\(surah.number):\(ayah.number)-\(lang.rawValue)") {
            expandedLexemeID = nil
            await recomputeSnapshot()
        }
    }

    private func recomputeSnapshot() async {
        let lang = store.language
        let allSurahs = repository.surahs
        guard !allSurahs.isEmpty else { return }
        let surahMap = Dictionary(uniqueKeysWithValues: allSurahs.map { ($0.number, $0) })
        await QuranWordByWordService.shared.ensureChapterLoaded(surah: surah.number, language: lang)
        let wbw = QuranWordByWordService.shared.words(surah: surah.number, ayah: ayah, language: lang)
        let built = await QuranTadabburEngine.shared.analyze(
            surah: surah,
            ayah: ayah,
            allSurahs: allSurahs,
            surahsByNumber: surahMap,
            wbwWords: wbw,
            language: lang
        )
        guard !Task.isCancelled else { return }
        withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
            snapshot = built
            // If user was on Mutasyabihat for a previous verse and this verse has 0 Mutasyabihat, keep UI helpful
        }
    }

    // MARK: - Segmented Tab Bar

    private func tabSelectorBar(
        snapshot: VerseTadabburSnapshot?,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        HStack(spacing: 4) {
            ForEach(InsightTab.allCases) { tab in
                let isSelected = (selectedTab == tab)
                let title: String = {
                    switch tab {
                    case .tadabbur:
                        return L.m(lang, en: "Tadabbur", id: "Tadabbur", nl: "Tadabbur", fr: "Tadabbur", de: "Tadabbur", zh: "参悟", ja: "タダッブル")
                    case .related:
                        return L.m(lang, en: "Related", id: "Ayat Terkait", nl: "Verwant", fr: "Liés", de: "Verwandt", zh: "关联经文", ja: "関連節")
                    case .mutasyabihat:
                        return L.m(lang, en: "Mutasyabihat", id: "Mutasyabihat", nl: "Mutasyabihat", fr: "Mutashabihat", de: "Mutaschabihat", zh: "相似经文", ja: "類似節")
                    }
                }()
                let countBadge: Int? = {
                    guard let snapshot else { return nil }
                    switch tab {
                    case .tadabbur: return nil
                    case .related: return snapshot.relatedVerses.isEmpty ? nil : snapshot.relatedVerses.count
                    case .mutasyabihat: return snapshot.mutasyabihat.isEmpty ? nil : snapshot.mutasyabihat.count
                    }
                }()

                Button {
                    guard selectedTab != tab else { return }
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.islandMorph) {
                        selectedTab = tab
                    }
                } label: {
                    HStack(spacing: 4.5) {
                        Text(title)
                            .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)

                        if let countBadge {
                            Text("\(countBadge)")
                                .font(.system(size: 10, weight: .bold).monospacedDigit())
                                .padding(.horizontal, 5.5)
                                .padding(.vertical, 1.5)
                                .background(
                                    isSelected ? t.primaryButtonLabel.opacity(0.20) : t.accent.opacity(0.14),
                                    in: Capsule(style: .continuous)
                                )
                        }
                    }
                    .foregroundStyle(isSelected ? t.primaryButtonLabel : t.primaryInk)
                    .frame(maxWidth: .infinity)
                    .frame(height: 34)
                    .background {
                        if isSelected {
                            Capsule(style: .continuous)
                                .fill(t.accent)
                                .matchedGeometryEffect(id: "tadabburInsightTabPill", in: tabNamespace)
                        }
                    }
                    .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3.5)
        .background(t.elevatedSurface, in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(t.hairline, lineWidth: 0.75)
        )
    }

    // MARK: - Tab 1: Deep Tadabbur Studio

    private func tadabburPanel(
        profile: TadabburDeepProfile,
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // 1. Discourse Archetype & Thematic Axis Card
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkle.magnifyingglass")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.accent)
                    Text(profile.discourseBadge)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(t.accent)
                    Spacer()
                }

                Text(profile.discourseExplanation)
                    .font(.system(size: 13))
                    .foregroundStyle(t.primaryInk.opacity(0.92))
                    .lineSpacing(4.0)
                    .fixedSize(horizontal: false, vertical: true)

                if !profile.thematicTags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(profile.thematicTags, id: \.self) { tag in
                                Text(tag)
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(t.insetSurface, in: Capsule(style: .continuous))
                            }
                        }
                    }
                }

                // Closing Divine Names / Fashilah Seal (when present on this verse)
                if let sealTitle = profile.divineSealTitle, let sealInsight = profile.divineSealInsight {
                    Divider().overlay(t.hairline)

                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(t.softGold)
                                .frame(width: 5, height: 5)
                            Text(
                                L.m(
                                    lang,
                                    en: "Divine Seal (Fashilah)",
                                    id: "Rahasia Penutup Ayat (Fashilah)",
                                    nl: "Goddelijk slot",
                                    fr: "Sceau divin du verset",
                                    de: "Göttliches Verssiegel",
                                    zh: "经文结语圣名",
                                    ja: "節末の御名（ファーシラ）"
                                )
                            )
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(t.softGold)
                        }

                        Text(sealTitle)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.primaryInk)

                        Text(sealInsight)
                            .font(.system(size: 12.5))
                            .foregroundStyle(t.secondaryInk)
                            .lineSpacing(3.6)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)

            // 2. Interactive Key Qur'anic Lexemes (Mufradat + Corpus Concordance)
            if !profile.keyLexemes.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(
                            L.m(
                                lang,
                                en: "Key Qur'anic Words · Mufradat",
                                id: "Mufradat Kunci & Jejak di Al-Qur'an",
                                nl: "Kernwoorden in de Koran",
                                fr: "Mots-clés coraniques",
                                de: "Schlüsselwörter im Koran",
                                zh: "核心词汇与全经索引",
                                ja: "重要語彙とクルアーン内の出現"
                            )
                        )
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(t.accent)

                        Spacer()

                        Text(
                            L.m(
                                lang,
                                en: "Tap word to trace",
                                id: "Ketuk kata untuk telusuri",
                                nl: "Tik om te verkennen",
                                fr: "Toucher pour explorer",
                                de: "Wort antippen",
                                zh: "点击查看同根经文",
                                ja: "語をタップして辿る"
                            )
                        )
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(t.secondaryInk)
                    }

                    VStack(spacing: 8) {
                        ForEach(profile.keyLexemes) { lex in
                            let isExpanded = (expandedLexemeID == lex.id)
                            VStack(alignment: .leading, spacing: 8) {
                                Button {
                                    guard !lex.samples.isEmpty else { return }
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.islandMorph) {
                                        expandedLexemeID = isExpanded ? nil : lex.id
                                    }
                                } label: {
                                    HStack(spacing: 10) {
                                        Text(lex.surfaceArabic)
                                            .font(store.arabicFontChoice.swiftUIFont(size: 20))
                                            .foregroundStyle(t.primaryInk)

                                        VStack(alignment: .leading, spacing: 1.5) {
                                            if !lex.meaning.isEmpty {
                                                Text(lex.meaning)
                                                    .font(.system(size: 12.5, weight: .semibold))
                                                    .foregroundStyle(t.primaryInk)
                                                    .lineLimit(1)
                                            }
                                            HStack(spacing: 5) {
                                                if !lex.transliteration.isEmpty {
                                                    Text(lex.transliteration)
                                                        .font(.system(size: 11))
                                                        .foregroundStyle(t.secondaryInk)
                                                }
                                                Text(
                                                    L.m(
                                                        lang,
                                                        en: "· \(lex.corpusVerseCount) verses",
                                                        id: "· \(lex.corpusVerseCount) ayat di Al-Qur'an",
                                                        nl: "· \(lex.corpusVerseCount) verzen",
                                                        fr: "· \(lex.corpusVerseCount) versets",
                                                        de: "· \(lex.corpusVerseCount) Verse",
                                                        zh: "· 全经出现 \(lex.corpusVerseCount) 处",
                                                        ja: "· 全\(lex.corpusVerseCount)節に出現"
                                                    )
                                                )
                                                .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                                                .foregroundStyle(t.accent)
                                            }
                                        }

                                        Spacer(minLength: 4)

                                        if !lex.samples.isEmpty {
                                            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                                .font(.system(size: 10.5, weight: .semibold))
                                                .foregroundStyle(t.secondaryInk)
                                        }
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(
                                        isExpanded ? t.accent.opacity(0.11) : t.insetSurface,
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    )
                                }
                                .buttonStyle(.plain)

                                if isExpanded && !lex.samples.isEmpty {
                                    VStack(spacing: 6) {
                                        ForEach(lex.samples) { sample in
                                            Button {
                                                QuranHaptics.selection()
                                                onStudyVerseInPlace(sample.surahNumber, sample.ayahNumber)
                                            } label: {
                                                VStack(alignment: .leading, spacing: 4) {
                                                    HStack {
                                                        Text("QS. \(sample.surahName) · \(sample.surahNumber):\(sample.ayahNumber)")
                                                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                                            .foregroundStyle(t.accent)
                                                        Spacer()
                                                        Image(systemName: "arrow.right")
                                                            .font(.system(size: 10, weight: .semibold))
                                                            .foregroundStyle(t.secondaryInk)
                                                    }
                                                    if !store.isTranslationOnlyActive {
                                                        Text(sample.arabicSnippet)
                                                            .font(store.arabicFontChoice.swiftUIFont(size: 17))
                                                            .foregroundStyle(t.primaryInk)
                                                            .frame(maxWidth: .infinity, alignment: .trailing)
                                                            .multilineTextAlignment(.trailing)
                                                    }
                                                    Text(sample.translationSnippet)
                                                        .font(.system(size: 11.5))
                                                        .foregroundStyle(t.secondaryInk)
                                                        .lineLimit(2)
                                                        .multilineTextAlignment(.leading)
                                                }
                                                .padding(11)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                                .background(t.insetSurface.opacity(0.68), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                    .padding(.leading, 8)
                                    .transition(.blurReplace)
                                }
                            }
                        }
                    }
                }
                .padding(16)
                .quranEditorialSurface(cornerRadius: 20)
            }

            // 3. Three Guided Tadabbur Lenses + 1-Tap Reflection to Journal
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(profile.lenses.enumerated()), id: \.element.id) { idx, lens in
                    if idx > 0 {
                        Divider().overlay(t.hairline)
                    }
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: lens.iconName)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(t.accent)
                            .frame(width: 26, height: 26)
                            .background(t.accent.opacity(0.12), in: Circle())
                            .padding(.top, 1)

                        VStack(alignment: .leading, spacing: 3.5) {
                            Text(lens.title)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(t.primaryInk)
                            Text(lens.prompt)
                                .font(.system(size: 12.8))
                                .foregroundStyle(t.secondaryInk)
                                .lineSpacing(3.8)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                Button {
                    QuranHaptics.selection()
                    let reflectionSeed = profile.lenses.map { "• \($0.title): \($0.prompt)" }.joined(separator: "\n")
                    store.startNoteWithQuote(surah: surah, ayah: ayah, tafsirExcerpt: reflectionSeed)
                } label: {
                    HStack(spacing: 6.5) {
                        QuranRoundedIcon(glyph: .notePen, size: 13, strokeWidth: 1.75)
                        Text(
                            L.m(
                                lang,
                                en: "Write Personal Tadabbur in Journal",
                                id: "Tulis Tadabbur Ayat Ini di Jurnal",
                                nl: "Schrijf Tadabbur in dagboek",
                                fr: "Écrire mon Tadabbur au journal",
                                de: "Tadabbur im Journal notieren",
                                zh: "将参悟写入个人日志",
                                ja: "この節のタダッブルをジャーナルに書く"
                            )
                        )
                        .font(.system(size: 12.5, weight: .semibold))
                    }
                    .foregroundStyle(t.accent)
                    .frame(maxWidth: .infinity)
                    .frame(height: 38)
                    .background(t.accent.opacity(0.12), in: Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 20)
        }
    }

    // MARK: - Tab 2: Related Verses Network (Tafsir bil Qur'an)

    private func relatedVersesPanel(
        links: [RelatedVerseLink],
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if links.isEmpty {
                emptyInsightState(
                    icon: "point.3.connected.trianglepath.dotted",
                    title: L.m(lang, en: "Unique Standalone Passage", id: "Ayat Berdiri Mandiri", nl: "Unieke passage", fr: "Passage singulier", de: "Eigenständiger Vers", zh: "独立主题经文", ja: "独立した節"),
                    subtitle: L.m(lang, en: "Explore the Key Words in the Tadabbur tab to trace individual roots across Surahs.", id: "Telusuri bagian Mufradat Kunci di tab Tadabbur untuk melihat jejak akar katanya di surah lain.", nl: "Gebruik Kernwoorden onder Tadabbur.", fr: "Consultez les mots-clés sous Tadabbur.", de: "Nutze die Schlüsselwörter unter Tadabbur.", zh: "可在「参悟」页点击核心词汇查看同根经文。", ja: "「タダッブル」タブの重要語彙から関連箇所を辿れます。"),
                    tokens: t
                )
            } else {
                ForEach(links) { link in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 6) {
                            Text("QS. \(link.surahName) · \(link.surahNumber):\(link.ayahNumber)")
                                .font(.system(size: 12, weight: .bold).monospacedDigit())
                                .foregroundStyle(t.accent)

                            Text("· Juz \(link.juz)")
                                .font(.system(size: 11, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)

                            Spacer()

                            if let kw = link.sharedArabicKeyword {
                                Text(kw)
                                    .font(store.arabicFontChoice.swiftUIFont(size: 13.5))
                                    .foregroundStyle(t.primaryInk)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(t.insetSurface, in: Capsule(style: .continuous))
                            }
                        }

                        Text(link.relationReason)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(link.isCuratedClassical ? t.softGold : t.secondaryInk)

                        if !store.isTranslationOnlyActive {
                            QuranArabicText(
                                text: link.arabic + " " + Ayah.toArabicDigits(link.ayahNumber),
                                font: store.arabicFontChoice.swiftUIFont(size: 21),
                                color: t.primaryInk,
                                lineSpacing: store.arabicFontChoice.lineSpacingAdjustment(for: 7)
                            )
                        }

                        Text(link.translation)
                            .font(.system(size: 12.8))
                            .foregroundStyle(t.secondaryInk)
                            .lineSpacing(3.6)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 8) {
                            Button {
                                QuranHaptics.selection()
                                onStudyVerseInPlace(link.surahNumber, link.ayahNumber)
                            } label: {
                                HStack(spacing: 5) {
                                    QuranRoundedIcon(glyph: .tafsirBook, size: 12, strokeWidth: 1.75)
                                    Text(
                                        L.m(
                                            lang,
                                            en: "Study Tafsir",
                                            id: "Buka Tafsirnya",
                                            nl: "Open Tafsir",
                                            fr: "Voir le Tafsir",
                                            de: "Tafsir öffnen",
                                            zh: "查看经注",
                                            ja: "解説を見る"
                                        )
                                    )
                                    .font(.system(size: 11.5, weight: .semibold))
                                }
                                .foregroundStyle(t.primaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .background(t.insetSurface, in: Capsule(style: .continuous))
                            }
                            .buttonStyle(.plain)

                            Button {
                                QuranHaptics.selection()
                                onOpenVerseInMushaf(link.surahNumber, link.ayahNumber, link.page)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "arrow.up.right")
                                        .font(.system(size: 11, weight: .bold))
                                    Text(
                                        L.m(
                                            lang,
                                            en: "Go to Verse",
                                            id: "Lompat ke Ayat",
                                            nl: "Ga naar vers",
                                            fr: "Aller au verset",
                                            de: "Zum Vers",
                                            zh: "跳转至经文",
                                            ja: "節へ移動"
                                        )
                                    )
                                    .font(.system(size: 11.5, weight: .semibold))
                                }
                                .foregroundStyle(t.accent)
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .background(t.accent.opacity(0.12), in: Capsule(style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(15)
                    .quranEditorialSurface(cornerRadius: 20)
                }
            }
        }
    }

    // MARK: - Tab 3: Mutasyabihat Wording Diff & Hifz Guard

    private func mutasyabihatPanel(
        matches: [MutasyabihatMatch],
        tokens t: QuranThemeTokens,
        lang: AppLanguage
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if matches.isEmpty {
                emptyInsightState(
                    icon: "checkmark.shield",
                    title: L.m(
                        lang,
                        en: "Distinctive Wording · Safe for Hifz",
                        id: "Lafaz Unik · Aman dari Tertukar Surah",
                        nl: "Unieke bewoording",
                        fr: "Formulation unique",
                        de: "Einzigartiger Wortlaut",
                        zh: "措辞独特 · 不易串章",
                        ja: "固有の語句 · 混同の心配なし"
                    ),
                    subtitle: L.m(
                        lang,
                        en: "No other verse in the Qur'an shares a confusing twin opening or near-identical phrasing with \(surah.number):\(ayah.number).",
                        id: "Tidak ada ayat lain di Al-Qur'an yang memiliki pembuka kembar atau susunan kalimat hampir identik dengan \(surah.number):\(ayah.number).",
                        nl: "Geen ander vers heeft een verwarrend gelijke opening.",
                        fr: "Aucun autre verset n'a une formulation quasi identique.",
                        de: "Kein anderer Vers hat einen nahezu identischen Wortlaut.",
                        zh: "全经中没有其他经文与 \(surah.number):\(ayah.number) 具有容易混淆的雷同开头或句式。",
                        ja: "クルアーン内に \(surah.number):\(ayah.number) と混同しやすい酷似表現はありません。"
                    ),
                    tokens: t
                )
            } else {
                // Legend banner explaining the colored differentiating word highlight
                HStack(spacing: 7) {
                    Circle()
                        .fill(t.accent)
                        .frame(width: 6.5, height: 6.5)
                    Text(
                        L.m(
                            lang,
                            en: "Highlighted words mark exact differences so your memorization never slips into another Surah.",
                            id: "Kata berwarna menandai titik pembeda lafaz agar hafalan tidak tertukar pindah ke surah lain.",
                            nl: "Gemarkeerde woorden tonen het precieze verschil voor je Hifz.",
                            fr: "Les mots colorés indiquent les différences exactes pour votre Hifz.",
                            de: "Farbige Wörter zeigen den genauen Unterschied für dein Hifz.",
                            zh: "高亮词语标出细微差异，防止背诵时串入其他章节。",
                            ja: "色付きの語が相違点を示し、暗記中の他章への混同を防ぎます。"
                        )
                    )
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(2.2)
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(t.accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                ForEach(matches) { item in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 6) {
                            Text("QS. \(item.surahName) · \(item.surahNumber):\(item.ayahNumber)")
                                .font(.system(size: 12, weight: .bold).monospacedDigit())
                                .foregroundStyle(t.primaryInk)

                            Spacer()

                            Text(item.badgeText(for: lang))
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(t.accent)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 3.5)
                                .background(t.accent.opacity(0.13), in: Capsule(style: .continuous))
                        }

                        // Word-Level Diff Attributed Arabic Text
                        Text(buildDiffAttributedArabic(tokens: item.diffTokens, themeTokens: t))
                            .lineSpacing(store.arabicFontChoice.lineSpacingAdjustment(for: 8))
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .environment(\.layoutDirection, .rightToLeft)

                        Text(item.translation)
                            .font(.system(size: 12.5))
                            .foregroundStyle(t.secondaryInk)
                            .lineSpacing(3.4)
                            .fixedSize(horizontal: false, vertical: true)

                        // Next-Verse Continuation Guard ("Lanjutannya di surah tersebut: ...")
                        if let nextAr = item.nextVerseContinuationArabic, let nextNum = item.nextVerseNumber {
                            HStack(spacing: 8) {
                                Text(
                                    L.m(
                                        lang,
                                        en: "Next (\(item.surahNumber):\(nextNum)):",
                                        id: "Lanjutannya (\(item.surahNumber):\(nextNum)):",
                                        nl: "Vervolg (\(item.surahNumber):\(nextNum)):",
                                        fr: "Suite (\(item.surahNumber):\(nextNum)):",
                                        de: "Folgevers (\(item.surahNumber):\(nextNum)):",
                                        zh: "下节衔接 (\(item.surahNumber):\(nextNum)):",
                                        ja: "続く節 (\(item.surahNumber):\(nextNum)):"
                                    )
                                )
                                .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)

                                Spacer(minLength: 4)

                                Text(nextAr)
                                    .font(store.arabicFontChoice.swiftUIFont(size: 15.5))
                                    .foregroundStyle(t.primaryInk.opacity(0.86))
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 7)
                            .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        HStack(spacing: 8) {
                            Button {
                                QuranHaptics.selection()
                                onStudyVerseInPlace(item.surahNumber, item.ayahNumber)
                            } label: {
                                Text(
                                    L.m(
                                        lang,
                                        en: "Compare Tafsir",
                                        id: "Bandingkan Tafsir",
                                        nl: "Vergelijk Tafsir",
                                        fr: "Comparer le Tafsir",
                                        de: "Tafsir vergleichen",
                                        zh: "对比经注",
                                        ja: "解説を比較"
                                    )
                                )
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .background(t.insetSurface, in: Capsule(style: .continuous))
                            }
                            .buttonStyle(.plain)

                            Button {
                                QuranHaptics.selection()
                                onOpenVerseInMushaf(item.surahNumber, item.ayahNumber, item.page)
                            } label: {
                                HStack(spacing: 4.5) {
                                    Image(systemName: "arrow.up.right")
                                        .font(.system(size: 10.5, weight: .bold))
                                    Text(
                                        L.m(
                                            lang,
                                            en: "Open in Surah",
                                            id: "Buka di Surah",
                                            nl: "Open in Soera",
                                            fr: "Ouvrir dans la sourate",
                                            de: "In Sure öffnen",
                                            zh: "在章内查看",
                                            ja: "章内で開く"
                                        )
                                    )
                                    .font(.system(size: 11.5, weight: .semibold))
                                }
                                .foregroundStyle(t.accent)
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .background(t.accent.opacity(0.12), in: Capsule(style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(15)
                    .quranEditorialSurface(cornerRadius: 20)
                }
            }
        }
    }

    private func buildDiffAttributedArabic(
        tokens: [MutasyabihatWordToken],
        themeTokens t: QuranThemeTokens
    ) -> AttributedString {
        var result = AttributedString()
        let arFont = store.arabicFontChoice.swiftUIFont(size: 21.5)
        for (idx, tok) in tokens.enumerated() {
            if idx > 0 {
                var space = AttributedString(" ")
                space.font = arFont
                result.append(space)
            }
            var piece = AttributedString(tok.surfaceArabic)
            piece.font = arFont
            piece.foregroundColor = tok.isSharedWithSource ? t.primaryInk.opacity(0.76) : t.accent
            result.append(piece)
        }
        return result
    }

    private func emptyInsightState(
        icon: String,
        title: String,
        subtitle: String,
        tokens t: QuranThemeTokens
    ) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(t.accent.opacity(0.85))
            Text(title)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(t.primaryInk)
            Text(subtitle)
                .font(.system(size: 12))
                .foregroundStyle(t.secondaryInk)
                .multilineTextAlignment(.center)
                .lineSpacing(2.8)
                .padding(.horizontal, 12)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 26)
        .padding(.horizontal, 14)
        .quranEditorialSurface(cornerRadius: 20)
    }
}
