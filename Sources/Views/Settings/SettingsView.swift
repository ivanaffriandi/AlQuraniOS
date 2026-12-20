import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Namespace private var modeNamespace

    @State private var showResetConfirm: Bool = false

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        ZStack {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    Text(L.settingsTitle(lang))
                        .font(.system(size: 24, weight: .semibold))
                        .tracking(-0.45)
                        .foregroundStyle(t.primaryInk)

                    prayerCard
                    appearanceCard
                    languageCard
                    typographyCard
                    audioCard
                    khatamGoalCard
                    aboutCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .containerRelativeFrame(.horizontal)
            }
            .quranStatusBarScrollBlur(extraHeight: 22)
        }
        .confirmationDialog(
            L.resetConfirmTitle(lang),
            isPresented: $showResetConfirm,
            titleVisibility: .visible
        ) {
            Button(L.resetLabel(lang), role: .destructive) {
                store.resetKhatamProgress()
            }
            Button(L.cancelLabel(lang), role: .cancel) {}
        }
    }

    // MARK: Prayer Times & Soft Chime Reminders (Offline, Zero Adhan!)

    private var prayerCard: some View {
        let t = theme.tokens
        let lang = store.language
        let resolved = PrayerCityPreset.resolve(presetID: store.prayerCityPresetID)
        let valueLabel = store.prayerCityPresetID == PrayerCityPreset.autoID
            ? "Auto (\(resolved.cityName))"
            : resolved.cityName
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(L.secPrayer(lang))

            VStack(spacing: 14) {
                QuranSettingsMenuRow(
                    title: L.prayerCityLabel(lang),
                    subtitle: L.prayerMethodNote(lang, resolved.method.name),
                    valueText: valueLabel
                ) {
                    Button {
                        QuranHaptics.selection()
                        store.prayerCityPresetID = PrayerCityPreset.autoID
                    } label: {
                        HStack {
                            Text(L.prayerZoneAuto(lang))
                            if store.prayerCityPresetID == PrayerCityPreset.autoID {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                    Divider()
                    ForEach(PrayerCityPreset.allPresets) { preset in
                        Button {
                            QuranHaptics.selection()
                            store.prayerCityPresetID = preset.id
                        } label: {
                            HStack {
                                Text(preset.cityName)
                                if store.prayerCityPresetID == preset.id {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                }

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.prayerAlertToggle(lang),
                    subtitle: L.prayerAlertSub(lang),
                    isOn: $store.prayerNotificationsEnabled
                )

                if store.prayerNotificationsEnabled {
                    Divider().overlay(t.hairline)

                    QuranToggleRow(
                        title: lang == .english ? "Prayer Time Alerts" : "Waktu Sholat 5 Waktu",
                        isOn: $store.notifyPrayerTimes
                    )

                    QuranToggleRow(
                        title: lang == .english ? "Daily Qur'an & Adhkar" : "Tilawah & Dzikir Harian",
                        isOn: $store.notifyDailyReadingAndAdhkar
                    )

                    QuranToggleRow(
                        title: lang == .english ? "Sunnah Fasting & Jumu'ah" : "Puasa Sunnah & Hari Jum'at",
                        isOn: $store.notifyFastingAndJumuah
                    )

                    Divider().overlay(t.hairline)

                    QuranSettingsMenuRow(
                        title: L.alertToneLabel(lang),
                        subtitle: store.prayerAlertSound.subtitle(for: lang),
                        valueText: store.prayerAlertSound.title(for: lang)
                    ) {
                        ForEach(PrayerAlertSound.allCases) { tone in
                            Button {
                                QuranHaptics.selection()
                                store.prayerAlertSound = tone
                                QuranPrayerNotifier.shared.previewSound(tone)
                            } label: {
                                HStack {
                                    Text(tone.title(for: lang))
                                    if store.prayerAlertSound == tone {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
            .animation(QuranLiquidSpring.morph, value: store.prayerNotificationsEnabled)
        }
    }

    // MARK: Appearance (8 Distinct Themes × Light / Dark / Auto)

    private var appearanceCard: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let isDark = isDarkResolved
        let activeTheme = store.effectiveTheme
        let isAutoOccasionActive = (activeTheme != store.selectedTheme)

        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(L.secAppearance(lang))

            VStack(spacing: 14) {
                Button {
                    QuranHaptics.selection()
                    store.showThemeSheet = true
                } label: {
                    HStack(spacing: 12) {
                        themeMiniSwatch(activeTheme, isDark: isDark)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(activeTheme.title(for: lang))
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)

                                if isAutoOccasionActive {
                                    Text(isEN ? "Today" : "Hari Ini")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(t.accent)
                                        .padding(.horizontal, 6.5)
                                        .frame(height: 17)
                                        .background(t.accent.opacity(0.13), in: Capsule())
                                }
                            }
                            Text(activeTheme.subtitle(for: lang, isDark: isDark))
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                        }

                        Spacer()

                        Text("\(QuranAppTheme.allCases.count)")
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                            .padding(.horizontal, 8.5)
                            .padding(.vertical, 3.5)
                            .background(t.insetSurface, in: Capsule())

                        QuranRoundedIcon(glyph: .chevronRight, size: 12.5)
                            .foregroundStyle(t.secondaryInk)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().overlay(t.hairline)

                QuranSegmentedPillTrack {
                    ForEach(AppearanceMode.allCases) { mode in
                        let selected = store.appearanceMode == mode
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) { store.appearanceMode = mode }
                        } label: {
                            HStack(spacing: 5.5) {
                                Image(systemName: mode == .light ? "sun.max" : (mode == .dark ? "moon" : "circle.lefthalf.filled"))
                                    .font(.system(size: 11.5, weight: .medium))
                                Text(mode.title(for: lang))
                                    .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                            }
                            .foregroundStyle(selected ? t.primaryInk : t.secondaryInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 32)
                            .modifier(ActiveGlassPillModifier(isActive: selected, id: "settingsModeSeg", namespace: modeNamespace))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: isEN ? "Jumu'ah & Islamic Days Theme" : "Tema Hari Jum'at & Hari Besar",
                    subtitle: isEN
                        ? "Automatic greeting & dedicated theme on first open of Friday and Islamic holidays"
                        : "Sambutan animasi & tema khusus otomatis saat buka aplikasi di hari Jum'at dan hari besar Islam",
                    isOn: Binding(
                        get: { store.autoSpecialDayThemeEnabled },
                        set: { newVal in
                            withAnimation(QuranLiquidSpring.morph) {
                                store.autoSpecialDayThemeEnabled = newVal
                                if newVal {
                                    store.manualThemeOverrideDateKey = ""
                                }
                            }
                        }
                    )
                )

                Divider().overlay(t.hairline)

                QuranSettingsMenuRow(
                    title: isEN ? "Preview Special Day" : "Pratinjau Hari Besar",
                    subtitle: isEN ? "Experience Friday & holiday welcome screens" : "Lihat tampilan sambutan Jum'at & hari besar Islam",
                    valueText: isEN ? "Open" : "Buka"
                ) {
                    ForEach(IslamicSpecialOccasion.allCases) { item in
                        Button {
                            QuranHaptics.selection()
                            store.previewSpecialOccasion(item)
                        } label: {
                            Label(item.menuTitle(for: lang), systemImage: item.systemIcon)
                        }
                    }
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    private func themeMiniSwatch(_ appTheme: QuranAppTheme, isDark: Bool) -> some View {
        let th = appTheme.previewTokens(isDark: isDark)
        return ZStack {
            th.canvas
            Text("ع")
                .font(store.arabicFontChoice.swiftUIFont(size: 18))
                .foregroundStyle(th.primaryInk)
                .offset(y: -1)
            Circle()
                .fill(th.accent)
                .frame(width: 7, height: 7)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(5)
        }
        .frame(width: 40, height: 40)
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(theme.tokens.strongHairline, lineWidth: 0.75)
        )
    }

    // MARK: Language (Unified Typography via QuranSettingsMenuRow)

    private var languageCard: some View {
        let lang = store.language
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(L.secLanguage(lang))

            QuranSettingsMenuRow(
                title: L.secLanguage(lang),
                subtitle: L.languageSubtitle(lang),
                valueText: store.language.displayName
            ) {
                ForEach(AppLanguage.allCases) { option in
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) { store.language = option }
                    } label: {
                        HStack {
                            Text(option.displayName)
                            if store.language == option { Image(systemName: "checkmark") }
                        }
                    }
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // MARK: Typography & Reading (Uniform 14pt labels + 13.5pt pill values!)

    private var typographyCard: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let isDark = isDarkResolved
        let translationOnly = store.isTranslationOnlyActive
        let sampleArabic = "ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ \u{FD3F}٢\u{FD3E}"
        let sampleTranslit = "Al-ḥamdu lillāhi rabbil-‘ālamīn"
        let sampleTrans = isEN
            ? "All praise is due to Allah, Lord of the worlds."
            : "Segala puji bagi Allah, Tuhan seluruh alam."
        let arabFont = store.arabicFontChoice.swiftUIFont(size: store.arabicFontSize)
        let translitSize = max(12.0, store.translationFontSize - 1.0)

        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(L.secTypography(lang))

            VStack(alignment: .leading, spacing: 14) {
                // Complete Live Sample Well: Arabic (with Tajwid!) + Transliteration + Translation
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(isEN ? "QS. Al-Fatihah · 1:2" : "QS. Al-Fatihah · 1:2")
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                        Spacer()
                        Text(store.readerDisplayMode.title(for: lang))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk)
                            .padding(.horizontal, 8)
                            .frame(height: 19)
                            .background(t.elevatedSurface, in: Capsule())
                    }

                    if !translationOnly {
                        Text(
                            QuranTajwidEngine.attributedSingleWord(
                                surahNumber: 1,
                                ayahNumber: 2,
                                wordText: sampleArabic,
                                font: arabFont,
                                baseColor: t.primaryInk,
                                isDark: isDark,
                                showTajwid: store.showTajwid
                            )
                        )
                        .lineSpacing(store.arabicFontChoice.lineSpacingAdjustment(for: store.arabicLineSpacing))
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .environment(\.layoutDirection, .rightToLeft)
                        .environment(\.openURL, OpenURLAction { _ in .handled })
                    }

                    VStack(alignment: .leading, spacing: 5) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(sampleTranslit)
                                .font(.system(size: translitSize))
                                .italic()
                                .foregroundStyle(store.showTransliteration ? t.accent : t.secondaryInk.opacity(0.55))
                                .frame(maxWidth: .infinity, alignment: .leading)

                            if !store.showTransliteration {
                                Text(isEN ? "Hidden" : "Nonaktif")
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk.opacity(0.75))
                                    .padding(.horizontal, 6)
                                    .frame(height: 16)
                                    .background(t.elevatedSurface, in: Capsule())
                            }
                        }

                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(sampleTrans)
                                .font(.system(size: translationOnly ? max(15.5, store.translationFontSize + 1.0) : store.translationFontSize))
                                .foregroundStyle((store.showTranslation || translationOnly) ? t.primaryInk.opacity(0.92) : t.secondaryInk.opacity(0.55))
                                .lineSpacing(translationOnly ? 5.0 : 3.4)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            if !store.showTranslation && !translationOnly {
                                Text(isEN ? "Hidden" : "Nonaktif")
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk.opacity(0.75))
                                    .padding(.horizontal, 6)
                                    .frame(height: 16)
                                    .background(t.elevatedSurface, in: Capsule())
                            }
                        }
                    }
                }
                .padding(14)
                .background(t.insetSurface.opacity(0.65), in: RoundedRectangle(cornerRadius: 15, style: .continuous))

                Divider().overlay(t.hairline)

                VStack(spacing: 6) {
                    HStack {
                        Text(L.arabicSize(lang))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text("\(Int(store.arabicFontSize))")
                            .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                    }
                    Slider(value: $store.arabicFontSize, in: 22...46, step: 1).tint(t.accent)
                }

                VStack(spacing: 6) {
                    HStack {
                        Text(L.translationSize(lang))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text(String(format: "%.1f", store.translationFontSize))
                            .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                    }
                    Slider(value: $store.translationFontSize, in: 12...20, step: 0.5).tint(t.accent)
                }

                Divider().overlay(t.hairline)

                QuranSettingsMenuRow(
                    title: L.arabicFont(lang),
                    valueText: store.arabicFontChoice.title(for: lang)
                ) {
                    ForEach(ArabicFontChoice.allCases) { choice in
                        Button {
                            QuranHaptics.selection()
                            store.arabicFontChoice = choice
                        } label: {
                            HStack {
                                Text(choice.title(for: lang))
                                if store.arabicFontChoice == choice { Image(systemName: "checkmark") }
                            }
                        }
                    }
                }

                Divider().overlay(t.hairline)

                QuranSettingsMenuRow(
                    title: L.readingMode(lang),
                    valueText: store.readerDisplayMode.title(for: lang)
                ) {
                    ForEach(ReaderDisplayMode.allCases) { m in
                        Button {
                            QuranHaptics.selection()
                            store.readerDisplayMode = m
                            if m == .translationOnly {
                                store.showTranslation = true
                            } else if !store.showArabic {
                                store.showArabic = true
                            }
                        } label: {
                            HStack {
                                Text(m.title(for: lang))
                                if store.readerDisplayMode == m { Image(systemName: "checkmark") }
                            }
                        }
                    }
                }

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.showArabic(lang),
                    subtitle: L.showArabicSub(lang),
                    isOn: Binding(
                        get: { store.readerDisplayMode != .translationOnly && store.showArabic },
                        set: { newVal in
                            withAnimation(QuranLiquidSpring.morph) {
                                store.showArabic = newVal
                                if !newVal {
                                    store.showTranslation = true
                                    store.readerDisplayMode = .translationOnly
                                } else if store.readerDisplayMode == .translationOnly {
                                    store.readerDisplayMode = .ayahList
                                }
                            }
                        }
                    )
                )

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.showWordByWord(lang),
                    subtitle: L.showWordByWordSub(lang),
                    isOn: $store.showWordByWord
                )
                .disabled(store.isTranslationOnlyActive)
                .opacity(store.isTranslationOnlyActive ? 0.45 : 1.0)

                Divider().overlay(t.hairline)

                QuranSettingsMenuRow(
                    title: L.defaultTafsirLabel(lang),
                    valueText: store.selectedTafsirEdition.shortTitle(for: lang)
                ) {
                    ForEach(TafsirEdition.allCases) { ed in
                        Button {
                            QuranHaptics.selection()
                            store.selectedTafsirEdition = ed
                        } label: {
                            HStack {
                                Text(ed.fullTitle(for: lang))
                                if store.selectedTafsirEdition == ed { Image(systemName: "checkmark") }
                            }
                        }
                    }
                }

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.showTajwid(lang),
                    subtitle: L.showTajwidSub(lang),
                    isOn: $store.showTajwid
                )

                Divider().overlay(t.hairline)

                Button {
                    QuranHaptics.selection()
                    store.showTajwidGuideSheet = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L.tajwidGuideTitle(lang))
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(L.tajwidGuideSub(lang))
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        QuranRoundedIcon(glyph: .chevronRight, size: 12.5)
                            .foregroundStyle(t.secondaryInk)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.showTranslation(lang),
                    subtitle: L.showTranslationSub(lang),
                    isOn: $store.showTranslation
                )

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.showTranslit(lang),
                    subtitle: L.showTranslitSub(lang),
                    isOn: $store.showTransliteration
                )
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // MARK: Audio & Reciter

    private var audioCard: some View {
        let t = theme.tokens
        let lang = store.language
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(L.secAudio(lang))

            VStack(spacing: 14) {
                QuranSettingsMenuRow(
                    title: L.defaultReciter(lang),
                    valueText: store.selectedReciter.shortName
                ) {
                    ForEach(QuranReciter.allCases) { q in
                        Button {
                            QuranHaptics.selection()
                            store.selectedReciter = q
                        } label: {
                            HStack {
                                Text(q.name)
                                if store.selectedReciter == q { Image(systemName: "checkmark") }
                            }
                        }
                    }
                }

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.autoAdvance(lang),
                    subtitle: L.autoAdvanceSub(lang),
                    isOn: $store.autoAdvanceSurah
                )

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: lang == .english ? "Live Word-by-Word Audio Sync" : "Sinkronisasi Audio Perkata Live",
                    subtitle: lang == .english
                        ? "Follow each recited Arabic word and its meaning in real time."
                        : "Ikuti kata Arab dan artinya sesuai tempo lantunan ayat.",
                    isOn: $store.audioWordSyncEnabled
                )

                Divider().overlay(t.hairline)

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.audioCache(lang))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Text(audio.formattedCacheSize)
                            .font(.system(size: 12).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }
                    Spacer()
                    QuranMicroPill(title: L.clearLabel(lang), glyph: .trashBin, isDisabled: audio.cacheSizeBytes == 0) {
                        Task {
                            await audio.clearAudioCache()
                            store.showToast(L.toastCacheCleared(lang))
                        }
                    }
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // MARK: Reading Goal

    private var khatamGoalCard: some View {
        let t = theme.tokens
        let lang = store.language
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(L.secGoal(lang))

            VStack(spacing: 14) {
                Stepper(value: $store.dailyPageGoal, in: 1...40) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.dailyGoal(lang))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Text(L.pagesPerDay(lang, store.dailyPageGoal))
                            .font(.system(size: 12).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }
                }

                Divider().overlay(t.hairline)

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.khatamProgress(lang))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Text("\(store.readPagesAllTime.count) / 604 \(L.pagesFull(lang)) · \(store.streakDays) \(L.daysUnit(lang))")
                            .font(.system(size: 12).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }
                    Spacer()
                    QuranMicroPill(title: L.resetLabel(lang), isDisabled: store.readPagesAllTime.isEmpty) {
                        showResetConfirm = true
                    }
                }

                Divider().overlay(t.hairline)

                Button {
                    QuranHaptics.selection()
                    store.showStackCustomizerSheet = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lang == .english ? "Home Widget Stack" : "Tumpukan Widget Beranda")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(lang == .english ? "Choose & reorder daily cards on Read" : "Pilih & urutkan kartu harian di halaman Baca")
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        QuranRoundedIcon(glyph: .chevronRight, size: 12)
                            .foregroundStyle(t.secondaryInk.opacity(0.7))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().overlay(t.hairline)

                Button {
                    QuranHaptics.selection()
                    store.showWidgetGuideSheet = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lang == .english ? "iPhone Home Screen Widgets" : "Widget Layar Utama iPhone")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(lang == .english ? "Add Prayer Times, Daily Verse & Khatam to iOS" : "Pasang Jadwal Sholat, Ayat Harian & Khatam di iOS")
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        QuranRoundedIcon(glyph: .chevronRight, size: 12)
                            .foregroundStyle(t.secondaryInk.opacity(0.7))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().overlay(t.hairline)

                Button {
                    QuranHaptics.selection()
                    store.showHilalSettingsSheet = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lang == .english ? "Islamic Calendar & Hilal Offset" : "Kalender Hijriah & Penyesuaian Hilal")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text("\(store.hijriMethod.shortTitle(for: lang)) · \(store.hijriDayOffset >= 0 ? "+\(store.hijriDayOffset)" : "\(store.hijriDayOffset)") \(L.daysUnit(lang))")
                                .font(.system(size: 12).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        QuranRoundedIcon(glyph: .chevronRight, size: 12)
                            .foregroundStyle(t.secondaryInk.opacity(0.7))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().overlay(t.hairline)

                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.viscous) {
                        store.showRamadanWelcomeOverlay = true
                    }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lang == .english ? "Preview Ramadan Arrival" : "Pratinjau Sambutan Ramadhan")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(lang == .english ? "Auto-plays on 1 Ramadan" : "Otomatis muncul saat masuk 1 Ramadhan")
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                        }
                        Spacer()
                        QuranRoundedIcon(glyph: .chevronRight, size: 12)
                            .foregroundStyle(t.secondaryInk.opacity(0.7))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // MARK: Simple About & Credits

    private var aboutCard: some View {
        let t = theme.tokens
        let lang = store.language
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(L.secAbout(lang))

            VStack(alignment: .leading, spacing: 12) {
                Button {
                    QuranHaptics.selection()
                    store.showSourcesSheet = true
                } label: {
                    HStack(spacing: 8) {
                        Text(L.sourcesDisclaimerRow(lang))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text(L.sourcesDisclaimerValue(lang))
                            .font(.system(size: 13.5, weight: .regular))
                            .foregroundStyle(t.secondaryInk)
                        QuranRoundedIcon(glyph: .chevronRight, size: 12)
                            .foregroundStyle(t.secondaryInk.opacity(0.7))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().overlay(t.hairline)
                infoRow(label: L.versionLabel(lang), value: "3.1.0")
                Divider().overlay(t.hairline)
                infoRow(label: L.createdByLabel(lang), value: L.authorName)
                Divider().overlay(t.hairline)
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.viscous) {
                        store.hasCompletedOnboarding = false
                    }
                } label: {
                    HStack {
                        Text(L.viewWelcome(lang))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        QuranRoundedIcon(glyph: .chevronRight, size: 12)
                            .foregroundStyle(t.secondaryInk.opacity(0.7))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)

            Text(L.copyrightLine)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(t.secondaryInk.opacity(0.72))
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 8)
        }
    }

    private func infoRow(label: String, value: String) -> some View {
        let t = theme.tokens
        return HStack {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(t.primaryInk)
            Spacer()
            Text(value)
                .font(.system(size: 13.5, weight: .regular))
                .foregroundStyle(t.secondaryInk)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(theme.tokens.secondaryInk)
            .padding(.leading, 4)
    }
}
