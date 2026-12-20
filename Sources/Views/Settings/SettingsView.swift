import SwiftUI
import UIKit

private enum SettingsSubpage: String, Hashable, Identifiable {
    case appearance
    case reading
    case audio
    case prayerAndHijri
    case widgetsAndGoals
    case reportIssue
    case about

    var id: String { rawValue }
}

private enum IssueReportCategory: String, CaseIterable, Identifiable, Codable {
    case uiBug
    case audioSync
    case quranText
    case prayerHijri
    case suggestion

    var id: String { rawValue }

    func title(isEN: Bool) -> String {
        switch self {
        case .uiBug: return isEN ? "UI & Layout Bug" : "Tampilan & UI"
        case .audioSync: return isEN ? "Audio & Word Sync" : "Audio & Perkata"
        case .quranText: return isEN ? "Qur'an Text & Tajwid" : "Teks & Tajwid"
        case .prayerHijri: return isEN ? "Prayer & Calendar" : "Sholat & Kalender"
        case .suggestion: return isEN ? "Suggestion" : "Saran Fitur"
        }
    }
}

private struct SavedIssueReportEntry: Codable, Identifiable, Equatable {
    let id: UUID
    let categoryRaw: String
    let locationContext: String
    let message: String
    let createdAt: Date
}

struct SettingsView: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var qiblaService: QuranQiblaService
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.openURL) private var openURL
    @Namespace private var modeNamespace

    @State private var settingsPath: [SettingsSubpage] = []
    @State private var showResetConfirm: Bool = false
    @State private var reportCategory: IssueReportCategory = .uiBug
    @State private var reportContextText: String = ""
    @State private var reportMessageText: String = ""
    @State private var includeDiagnostics: Bool = true
    @State private var savedReports: [SavedIssueReportEntry] = []
    @FocusState private var isReportFieldFocused: Bool

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let resolvedCity = PrayerCityPreset.resolve(presetID: store.prayerCityPresetID)

        NavigationStack(path: $settingsPath) {
            ZStack(alignment: .top) {
                QuranLiquidCanvas()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        // Group 1: Visual, Reading & Audio
                        VStack(spacing: 0) {
                            settingsNavRow(
                                icon: "swatchpalette",
                                title: isEN ? "Appearance & Language" : "Tampilan & Bahasa",
                                value: store.effectiveTheme.title(for: lang)
                            ) {
                                settingsPath.append(.appearance)
                            }

                            rowDivider

                            settingsNavRow(
                                icon: "textformat.size",
                                title: isEN ? "Reading & Typography" : "Bacaan & Tipografi",
                                value: "\(Int(store.arabicFontSize))pt · \(store.readerDisplayMode.title(for: lang))"
                            ) {
                                settingsPath.append(.reading)
                            }

                            rowDivider

                            settingsNavRow(
                                icon: "waveform",
                                title: isEN ? "Audio & Recitation" : "Audio & Murottal",
                                value: store.selectedReciter.shortName
                            ) {
                                settingsPath.append(.audio)
                            }
                        }
                        .quranEditorialSurface(cornerRadius: 20)

                        // Group 2: Prayer, Alerts, Hijri & Widgets
                        VStack(spacing: 0) {
                            settingsNavRow(
                                icon: "bell",
                                title: isEN ? "Prayer, Alerts & Hijri" : "Sholat, Notifikasi & Hijriah",
                                value: resolvedCity.cityName
                            ) {
                                settingsPath.append(.prayerAndHijri)
                            }

                            rowDivider

                            settingsNavRow(
                                icon: "square.grid.2x2",
                                title: isEN ? "Widgets & Reading Goals" : "Widget & Target Baca",
                                value: isEN ? "\(store.dailyPageGoal) p/day" : "\(store.dailyPageGoal) hal/hr"
                            ) {
                                settingsPath.append(.widgetsAndGoals)
                            }
                        }
                        .quranEditorialSurface(cornerRadius: 20)

                        // Group 3: Support, Report & About
                        VStack(spacing: 0) {
                            settingsNavRow(
                                icon: "exclamationmark.bubble",
                                title: isEN ? "Report an Issue" : "Laporkan Masalah",
                                value: isEN ? "Bug & Feedback" : "Bug & Masukan"
                            ) {
                                settingsPath.append(.reportIssue)
                            }

                            rowDivider

                            settingsNavRow(
                                icon: "info.circle",
                                title: isEN ? "About & Sources" : "Tentang & Sumber",
                                value: "v3.6.0"
                            ) {
                                settingsPath.append(.about)
                            }
                        }
                        .quranEditorialSurface(cornerRadius: 20)

                        Text(L.copyrightLine)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk.opacity(0.72))
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 4)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 60)
                    .padding(.bottom, 96)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .quranStatusBarScrollBlur()

                // Floating Top-Corner Native iOS 26 / 27 Liquid Glass Title Bar
                settingsGlassHeaderContainer {
                    HStack(spacing: 10) {
                        Text(L.settingsTitle(lang))
                            .font(.system(size: 15.5, weight: .semibold))
                            .tracking(-0.2)
                            .foregroundStyle(t.primaryInk)
                            .lineLimit(1)
                            .padding(.horizontal, 16)
                            .frame(height: 40)
                            .quranGlassCapsule(interactive: false)

                        Spacer()
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .zIndex(20)
            }
            .quranRootTabBarVisibility()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: SettingsSubpage.self) { subpage in
                subpageView(subpage, lang: lang, isEN: isEN)
                    .toolbar(.hidden, for: .navigationBar)
                    .quranEnableNativeSwipeBack()
            }
        }
        .onAppear {
            store.isInsideSettingsSubpage = !settingsPath.isEmpty
            if settingsPath.isEmpty {
                QuranTabBarAnimator.forceRevealActiveTabBar(animated: false)
            }
            loadSavedIssueReports()
        }
        .onChange(of: settingsPath) { _, newPath in
            withAnimation(QuranLiquidSpring.viscous) {
                store.isInsideSettingsSubpage = !newPath.isEmpty
            }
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

    // MARK: - Subpage Router

    @ViewBuilder
    private func subpageView(_ subpage: SettingsSubpage, lang: AppLanguage, isEN: Bool) -> some View {
        switch subpage {
        case .appearance:
            settingsSubpageContainer(title: isEN ? "Appearance & Language" : "Tampilan & Bahasa", lang: lang) {
                appearanceCard
                languageCard
            }
        case .reading:
            settingsSubpageContainer(title: isEN ? "Reading & Typography" : "Bacaan & Tipografi", lang: lang) {
                typographyCard
            }
        case .audio:
            settingsSubpageContainer(title: isEN ? "Audio & Recitation" : "Audio & Murottal", lang: lang) {
                audioCard
            }
        case .prayerAndHijri:
            settingsSubpageContainer(title: isEN ? "Prayer, Alerts & Hijri" : "Sholat, Notifikasi & Hijriah", lang: lang) {
                prayerCard
                hijriSettingsCard
            }
        case .widgetsAndGoals:
            settingsSubpageContainer(title: isEN ? "Widgets & Reading Goals" : "Widget & Target Baca", lang: lang) {
                khatamGoalCard
            }
        case .reportIssue:
            settingsSubpageContainer(title: isEN ? "Report an Issue" : "Laporkan Masalah", lang: lang) {
                reportIssueCard(isEN: isEN)
            }
        case .about:
            settingsSubpageContainer(title: isEN ? "About & Sources" : "Tentang & Sumber", lang: lang) {
                aboutCard
            }
        }
    }

    @ViewBuilder
    private func settingsGlassHeaderContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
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

    private func settingsSubpageContainer<Content: View>(
        title: String,
        lang: AppLanguage,
        @ViewBuilder content: () -> Content
    ) -> some View {
        let t = theme.tokens
        return ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    content()
                }
                .padding(.horizontal, 18)
                .padding(.top, 60)
                .padding(.bottom, max(54, QuranDeviceMetrics.rawBottomInset + 32))
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.interactively)
            .ignoresSafeArea(.container, edges: .bottom)
            .quranStatusBarScrollBlur()

            // Floating Native iOS 26 / 27 Liquid Glass Back Orb + Title Capsule
            settingsGlassHeaderContainer {
                HStack(spacing: 8) {
                    Button {
                        QuranHaptics.light()
                        if !settingsPath.isEmpty {
                            settingsPath.removeLast()
                        }
                    } label: {
                        QuranRoundedIcon(glyph: .backArrow, size: 15, strokeWidth: 2.0)
                            .foregroundStyle(t.primaryInk)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                            .quranGlassOrb(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(lang == .english ? "Back" : "Kembali")

                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .tracking(-0.15)
                        .foregroundStyle(t.primaryInk)
                        .lineLimit(1)
                        .padding(.horizontal, 15)
                        .frame(height: 40)
                        .quranGlassCapsule(interactive: false)

                    Spacer()
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .zIndex(20)
        }
    }

    // MARK: - Grouped Root Navigation Row Components

    private var rowDivider: some View {
        Divider()
            .overlay(theme.tokens.hairline)
            .padding(.leading, 59)
    }

    private func settingsNavRow(
        icon: String,
        title: String,
        value: String,
        action: @escaping () -> Void
    ) -> some View {
        let t = theme.tokens
        return Button {
            QuranHaptics.selection()
            action()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 14.5, weight: .medium))
                    .symbolRenderingMode(.monochrome)
                    .foregroundStyle(t.primaryInk.opacity(0.86))
                    .frame(width: 32, height: 32)
                    .background(t.insetSurface, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(t.hairline, lineWidth: 0.75)
                    )

                Text(title)
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)

                Spacer(minLength: 8)

                Text(value)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
                    .truncationMode(.tail)

                QuranRoundedIcon(glyph: .chevronRight, size: 11.5)
                    .foregroundStyle(t.secondaryInk.opacity(0.65))
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 12.5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: Prayer Times & Soft Chime Reminders (Offline, Zero Adhan!)

    private var prayerCard: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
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

                Button {
                    QuranHaptics.selection()
                    qiblaService.requestGPSForPrayerTimes { city in
                        store.prayerCityPresetID = PrayerCityPreset.gpsID
                        store.showToast(isEN ? "Location set to \(city)" : "Lokasi disetel ke \(city)")
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: store.prayerCityPresetID == PrayerCityPreset.gpsID ? "location.fill" : "location")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(t.accent)
                            .frame(width: 28, height: 28)
                            .background(t.accent.opacity(0.12), in: Circle())

                        VStack(alignment: .leading, spacing: 1.5) {
                            Text(isEN ? "Use Current GPS Location" : "Gunakan Lokasi GPS Saat Ini")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(isEN ? "Update prayer schedule from device coordinates" : "Perbarui jadwal sholat sesuai koordinat perangkat")
                                .font(.system(size: 12))
                                .foregroundStyle(t.secondaryInk)
                        }

                        Spacer()

                        if qiblaService.isLocatingGPS {
                            ProgressView().controlSize(.small).tint(t.accent)
                        } else if store.prayerCityPresetID == PrayerCityPreset.gpsID {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 15))
                                .foregroundStyle(t.accent)
                        } else {
                            QuranRoundedIcon(glyph: .chevronRight, size: 12)
                                .foregroundStyle(t.secondaryInk.opacity(0.7))
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.prayerAlertToggle(lang),
                    subtitle: L.prayerAlertSub(lang),
                    isOn: $store.prayerNotificationsEnabled
                )

                if store.prayerNotificationsEnabled {
                    Divider().overlay(t.hairline)

                    QuranToggleRow(
                        title: isEN ? "Prayer Time Alerts" : "Waktu Sholat 5 Waktu",
                        isOn: $store.notifyPrayerTimes
                    )

                    QuranToggleRow(
                        title: isEN ? "Daily Qur'an & Adhkar" : "Tilawah & Dzikir Harian",
                        isOn: $store.notifyDailyReadingAndAdhkar
                    )

                    QuranToggleRow(
                        title: isEN ? "Sunnah Fasting & Jumu'ah" : "Puasa Sunnah & Hari Jum'at",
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

    private var hijriSettingsCard: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(isEN ? "Hijri Calendar" : "Kalender Hijriah")

            VStack(spacing: 14) {
                Button {
                    QuranHaptics.selection()
                    store.showHilalSettingsSheet = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(isEN ? "Islamic Calendar & Hilal Offset" : "Kalender Hijriah & Penyesuaian Hilal")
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
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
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

    // MARK: Language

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

    // MARK: Typography & Reading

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
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("QS. Al-Fatihah · 1:2")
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

    // MARK: Reading Goal & Widgets

    private var khatamGoalCard: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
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
                            Text(isEN ? "Home Widget Stack" : "Tumpukan Widget Beranda")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(isEN ? "Choose & reorder daily cards on Read" : "Pilih & urutkan kartu harian di halaman Baca")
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
                            Text(isEN ? "iPhone Home Screen Widgets" : "Widget Layar Utama iPhone")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(isEN ? "Add Prayer Times, Daily Verse & Khatam to iOS" : "Pasang Jadwal Sholat, Ayat Harian & Khatam di iOS")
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
                    withAnimation(QuranLiquidSpring.viscous) {
                        store.showRamadanWelcomeOverlay = true
                    }
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(isEN ? "Preview Ramadan Arrival" : "Pratinjau Sambutan Ramadhan")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(t.primaryInk)
                            Text(isEN ? "Auto-plays on 1 Ramadan" : "Otomatis muncul saat masuk 1 Ramadhan")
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

    // MARK: Inline About, Verified Text Sources & Scholarly Note (Zero Separate Drawer!)

    private var aboutCard: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)

        return VStack(alignment: .leading, spacing: 18) {
            // 1. Verified Text, Tafsir & Audio Sources Inline Section
            VStack(alignment: .leading, spacing: 8) {
                sectionTitle(L.sourcesDisclaimerRow(lang))

                VStack(spacing: 0) {
                    inlineSourceColophonRow(
                        label: isEN ? "Mushaf Script" : "Teks Mushaf",
                        edition: "Rasm Uthmani · 114 Surahs · 6,236 Ayahs",
                        archive: "Tanzil Project · AlQuran Cloud",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    inlineSourceColophonRow(
                        label: isEN ? "Indonesian" : "Terjemahan ID",
                        edition: "Terjemahan & Tafsir Tahlili",
                        archive: "Kementerian Agama RI (EQuran.id)",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    inlineSourceColophonRow(
                        label: isEN ? "English" : "Terjemahan EN",
                        edition: "Saheeh International",
                        archive: "AlQuran Cloud Archive",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    inlineSourceColophonRow(
                        label: isEN ? "Classical Tafsir" : "Kitab Tafsir",
                        edition: "Ibn Kathir · Al-Jalalayn · Ma'ariful Qur'an",
                        archive: "Quran.com v4 · Open Tafsir Library",
                        tokens: t
                    )

                    Divider().overlay(t.hairline).padding(.horizontal, 16)

                    inlineSourceColophonRow(
                        label: isEN ? "Adhkar & Audio" : "Dzikir & Audio",
                        edition: "Hisnul Muslim · Murattal Recitations",
                        archive: "EveryAyah.com · Kemenag / MWL",
                        tokens: t
                    )
                }
                .quranEditorialSurface(cornerRadius: 18)

                VStack(alignment: .leading, spacing: 7) {
                    Text(isEN ? "Reader Note" : "Catatan Pembaca")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(t.secondaryInk)

                    Text(
                        isEN
                            ? "All Qur'an script, translations, tafsir, and adhkar are displayed verbatim from their original scholarly sources without alteration. As an independent reading tool rather than an official tashih or fatwa body, we encourage consulting a certified printed Mushaf and qualified teachers (ulama / ustadz) for recitation (talaqqi) and religious rulings (fiqh)."
                            : "Seluruh teks Arab Al-Qur'an, terjemahan, tafsir, dan dzikir ditampilkan sesuai naskah sumbernya tanpa pengubahan. Aplikasi ini dibuat sebagai pendamping baca harian independen, bukan lembaga fatwa atau instansi tashih resmi. Untuk bimbingan bacaan (talaqqi) dan hukum fikih, silakan merujuk pada mushaf cetak bertashih resmi serta guru atau ustadz/ulama."
                    )
                    .font(.system(size: 12.5))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(3.8)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .quranEditorialSurface(cornerRadius: 16)
                .padding(.top, 4)
            }

            // 2. Application Credits & Version
            VStack(alignment: .leading, spacing: 8) {
                sectionTitle(L.secAbout(lang))

                VStack(alignment: .leading, spacing: 12) {
                    infoRow(label: L.versionLabel(lang), value: "3.6.0")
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
    }

    private func inlineSourceColophonRow(
        label: String,
        edition: String,
        archive: String,
        tokens t: QuranThemeTokens
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                Spacer(minLength: 8)
                Text(archive)
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(t.secondaryInk.opacity(0.72))
                    .lineLimit(1)
            }

            Text(edition)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(t.primaryInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12.5)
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

    // MARK: - Report an Issue & Feedback Subpage

    private static let savedReportsStorageKey = "quran.settings.savedIssueReports.v1"

    private func loadSavedIssueReports() {
        guard let data = UserDefaults.standard.data(forKey: Self.savedReportsStorageKey),
              let decoded = try? JSONDecoder().decode([SavedIssueReportEntry].self, from: data) else {
            return
        }
        savedReports = decoded
    }

    private func persistSavedIssueReports(_ list: [SavedIssueReportEntry]) {
        savedReports = list
        if let encoded = try? JSONEncoder().encode(list) {
            UserDefaults.standard.set(encoded, forKey: Self.savedReportsStorageKey)
        }
    }

    private func formattedIssueReportBody(isEN: Bool) -> String {
        let trimmedMsg = reportMessageText.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCtx = reportContextText.trimmingCharacters(in: .whitespacesAndNewlines)
        var lines: [String] = []
        lines.append("Category: \(reportCategory.title(isEN: true))")
        if !trimmedCtx.isEmpty {
            lines.append("Screen / Verse: \(trimmedCtx)")
        }
        lines.append("")
        lines.append(trimmedMsg)
        if includeDiagnostics {
            let device = UIDevice.current
            lines.append("")
            lines.append("--- Diagnostics ---")
            lines.append("App: Al-Qur'an v3.6.0 (Build 27)")
            lines.append("System: \(device.systemName) \(device.systemVersion) (\(device.model))")
            lines.append("Theme: \(store.effectiveTheme.rawValue) (\(store.appearanceMode.rawValue))")
            lines.append("Reading Mode: \(store.readerDisplayMode.rawValue) · Font: \(store.arabicFontChoice.rawValue)")
            if let lr = store.lastRead {
                lines.append("Last Read: QS \(lr.surahNumber):\(lr.ayahNumber) (p. \(lr.page))")
            }
        }
        return lines.joined(separator: "\n")
    }

    private func recordLocalReportEntry() {
        let trimmed = reportMessageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let entry = SavedIssueReportEntry(
            id: UUID(),
            categoryRaw: reportCategory.rawValue,
            locationContext: reportContextText.trimmingCharacters(in: .whitespacesAndNewlines),
            message: trimmed,
            createdAt: Date()
        )
        let updated = [entry] + savedReports.prefix(9)
        persistSavedIssueReports(Array(updated))
    }

    private func reportIssueCard(isEN: Bool) -> some View {
        let t = theme.tokens
        let canSubmit = !reportMessageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        return VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                sectionTitle(isEN ? "Category" : "Kategori Laporan")

                QuranScrollablePillTrack(bleedLeading: 2, bleedTrailing: 2, featherWidth: 16) {
                    HStack(spacing: 8) {
                        ForEach(IssueReportCategory.allCases) { cat in
                            let selected = (reportCategory == cat)
                            Button {
                                QuranHaptics.selection()
                                withAnimation(QuranLiquidSpring.morph) {
                                    reportCategory = cat
                                }
                            } label: {
                                Text(cat.title(isEN: isEN))
                                    .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? t.primaryButtonLabel : t.primaryInk)
                                    .padding(.horizontal, 13)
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
            }

            VStack(alignment: .leading, spacing: 8) {
                sectionTitle(isEN ? "Details" : "Detail Masalah / Masukan")

                VStack(alignment: .leading, spacing: 12) {
                    TextField(
                        isEN ? "Screen or Surah / Verse (optional)" : "Halaman atau Surah / Ayat (opsional)",
                        text: $reportContextText
                    )
                    .font(.system(size: 14))
                    .foregroundStyle(t.primaryInk)
                    .focused($isReportFieldFocused)

                    Divider().overlay(t.hairline)

                    ZStack(alignment: .topLeading) {
                        if reportMessageText.isEmpty {
                            Text(
                                isEN
                                    ? "Describe the bug, visual glitch, text correction, or idea so we can fix it cleanly."
                                    : "Ceritakan bug, tampilan yang kurang pas, koreksi teks, atau saran perbaikan secara jelas."
                            )
                            .font(.system(size: 14))
                            .foregroundStyle(t.secondaryInk.opacity(0.65))
                            .padding(.top, 8)
                            .padding(.leading, 4)
                            .allowsHitTesting(false)
                        }

                        TextEditor(text: $reportMessageText)
                            .font(.system(size: 14))
                            .foregroundStyle(t.primaryInk)
                            .scrollContentBackground(.hidden)
                            .focused($isReportFieldFocused)
                            .frame(minHeight: 128)
                    }

                    Divider().overlay(t.hairline)

                    QuranToggleRow(
                        title: isEN ? "Include App & Device Info" : "Sertakan Info Aplikasi & Perangkat",
                        subtitle: isEN ? "Attaches version, iOS, theme & reading mode" : "Lampirkan versi aplikasi, iOS, tema & mode baca",
                        isOn: $includeDiagnostics
                    )
                }
                .padding(15)
                .quranEditorialSurface(cornerRadius: 18)
            }

            HStack(spacing: 10) {
                Button {
                    guard canSubmit else { return }
                    isReportFieldFocused = false
                    quranDismissKeyboard()
                    let reportBody = formattedIssueReportBody(isEN: isEN)
                    let subject = "[Al-Qur'an v3.6.0] \(reportCategory.title(isEN: true))"
                    recordLocalReportEntry()
                    UIPasteboard.general.string = reportBody

                    let subjEnc = subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                    let bodyEnc = reportBody.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                    if let mailURL = URL(string: "mailto:ivanaffriandi@icloud.com?subject=\(subjEnc)&body=\(bodyEnc)"),
                       UIApplication.shared.canOpenURL(mailURL) {
                        openURL(mailURL)
                    } else {
                        QuranShareCardRenderer.presentSystemShare(items: ["\(subject)\n\n\(reportBody)"])
                    }
                    reportMessageText = ""
                    reportContextText = ""
                    store.showSavedFeedback(isEN ? "Report prepared" : "Laporan disiapkan")
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "paperplane")
                            .font(.system(size: 13, weight: .semibold))
                        Text(isEN ? "Send Report" : "Kirim Laporan")
                            .font(.system(size: 13.5, weight: .semibold))
                    }
                    .foregroundStyle(canSubmit ? t.primaryButtonLabel : t.secondaryInk.opacity(0.5))
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(
                        canSubmit ? t.accent : t.insetSurface,
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
                .disabled(!canSubmit)

                Button {
                    guard canSubmit else { return }
                    isReportFieldFocused = false
                    quranDismissKeyboard()
                    let reportBody = formattedIssueReportBody(isEN: isEN)
                    recordLocalReportEntry()
                    UIPasteboard.general.string = reportBody
                    reportMessageText = ""
                    reportContextText = ""
                    QuranHaptics.success()
                    store.showSavedFeedback(isEN ? "Saved & copied" : "Tersimpan & disalin")
                } label: {
                    HStack(spacing: 6) {
                        QuranRoundedIcon(glyph: .copyStack, size: 13, weight: .semibold)
                        Text(isEN ? "Save & Copy" : "Simpan & Salin")
                            .font(.system(size: 13.5, weight: .semibold))
                    }
                    .foregroundStyle(canSubmit ? t.primaryInk : t.secondaryInk.opacity(0.5))
                    .padding(.horizontal, 16)
                    .frame(height: 44)
                    .quranGlassCapsule(interactive: true)
                }
                .buttonStyle(.plain)
                .disabled(!canSubmit)
            }

            if !savedReports.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    sectionTitle(isEN ? "Recent Reports" : "Riwayat Laporan")

                    VStack(spacing: 0) {
                        ForEach(Array(savedReports.enumerated()), id: \.element.id) { idx, item in
                            let cat = IssueReportCategory(rawValue: item.categoryRaw) ?? .uiBug
                            HStack(alignment: .top, spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(cat.title(isEN: isEN))
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(t.accent)
                                        if !item.locationContext.isEmpty {
                                            Text("· \(item.locationContext)")
                                                .font(.system(size: 11.5, weight: .medium))
                                                .foregroundStyle(t.secondaryInk)
                                                .lineLimit(1)
                                        }
                                        Spacer()
                                        Text(item.createdAt, style: .date)
                                            .font(.system(size: 10.5).monospacedDigit())
                                            .foregroundStyle(t.secondaryInk.opacity(0.75))
                                    }

                                    Text(item.message)
                                        .font(.system(size: 13))
                                        .foregroundStyle(t.primaryInk)
                                        .fixedSize(horizontal: false, vertical: true)
                                }

                                Button {
                                    UIPasteboard.general.string = item.message
                                    QuranHaptics.light()
                                    store.showToast(L.toastCopied(store.language))
                                } label: {
                                    QuranRoundedIcon(glyph: .copyStack, size: 12.5)
                                        .foregroundStyle(t.secondaryInk)
                                        .frame(width: 28, height: 28)
                                        .background(t.insetSurface, in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 15)
                            .padding(.vertical, 12)

                            if idx < savedReports.count - 1 {
                                Divider().overlay(t.hairline).padding(.horizontal, 15)
                            }
                        }
                    }
                    .quranEditorialSurface(cornerRadius: 18)
                }
            }
        }
    }
}
