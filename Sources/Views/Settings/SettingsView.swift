import SwiftUI
import UIKit

enum SettingsSubpage: String, Hashable, Identifiable {
    case appearance
    case reading
    case audio
    case prayerAndHijri
    case widgetsAndGoals
    case iCloudSync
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

    var systemIcon: String {
        switch self {
        case .uiBug: return "sparkles.rectangle.stack"
        case .audioSync: return "waveform.badge.exclamationmark"
        case .quranText: return "character.book.closed.ar"
        case .prayerHijri: return "moon.stars"
        case .suggestion: return "lightbulb"
        }
    }

    func title(isEN: Bool) -> String {
        switch self {
        case .uiBug: return isEN ? "UI & Layout" : "Tampilan & UI"
        case .audioSync: return isEN ? "Audio & Sync" : "Audio & Perkata"
        case .quranText: return isEN ? "Text & Tajwid" : "Teks & Tajwid"
        case .prayerHijri: return isEN ? "Prayer & Calendar" : "Sholat & Kalender"
        case .suggestion: return isEN ? "Feature Idea" : "Ide & Saran"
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

// MARK: - Root Settings Screen (Isolated View Graph — Zero Cross-HostingController Namespace, Zero Blank Collapse!)

struct SettingsView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var qiblaService: QuranQiblaService
    @ObservedObject private var cloudSync = QuranCloudSyncService.shared
    @Environment(\.quranTheme) private var theme

    @State private var settingsPath: [SettingsSubpage] = []

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)
        let resolvedCity = PrayerCityPreset.resolve(presetID: store.prayerCityPresetID)
        let offlineReciterSummary: String = {
            let count = audio.downloadedSurahCount(for: store.selectedReciter)
            if count == 114 {
                return "\(store.selectedReciter.shortName) · Offline"
            } else if count > 0 {
                return "\(store.selectedReciter.shortName) · \(count)/114"
            }
            return store.selectedReciter.shortName
        }()

        NavigationStack(path: $settingsPath) {
            ZStack(alignment: .top) {
                QuranLiquidCanvas()

                ScrollViewReader { settingsScrollProxy in
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 18) {
                            Color.clear
                                .frame(height: 1)
                                .padding(.bottom, -17)
                                .id("settings-root-top")

                            // Group 1: Visual, Reading & Audio
                        VStack(spacing: 0) {
                            settingsNavRow(
                                icon: "swatchpalette",
                                title: isEN ? "Appearance & Language" : "Tampilan & Bahasa",
                                value: store.effectiveTheme.title(for: lang)
                            ) {
                                settingsPath = [.appearance]
                            }

                            rowDivider

                            settingsNavRow(
                                icon: "textformat.size",
                                title: isEN ? "Reading & Typography" : "Bacaan & Tipografi",
                                value: "\(Int(store.arabicFontSize))pt · \(store.readerDisplayMode.title(for: lang))"
                            ) {
                                settingsPath = [.reading]
                            }

                            rowDivider

                            settingsNavRow(
                                icon: "waveform",
                                title: isEN ? "Audio & Offline Downloads" : "Audio & Unduhan Offline",
                                value: offlineReciterSummary
                            ) {
                                settingsPath = [.audio]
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
                                settingsPath = [.prayerAndHijri]
                            }

                            rowDivider

                            settingsNavRow(
                                icon: "square.grid.2x2",
                                title: isEN ? "Widgets & Reading Goals" : "Widget & Target Baca",
                                value: isEN ? "\(store.dailyPageGoal) p/day" : "\(store.dailyPageGoal) hal/hr"
                            ) {
                                settingsPath = [.widgetsAndGoals]
                            }

                            rowDivider

                            settingsNavRow(
                                icon: "icloud",
                                title: isEN ? "Native iCloud Sync" : "Sinkronisasi iCloud",
                                value: store.iCloudSyncEnabled
                                    ? (cloudSync.isICloudAccountSignedIn ? "iCloud" : (isEN ? "On" : "Aktif"))
                                    : (isEN ? "Paused" : "Dijeda")
                            ) {
                                settingsPath = [.iCloudSync]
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
                                settingsPath = [.reportIssue]
                            }

                            rowDivider

                            settingsNavRow(
                                icon: "info.circle",
                                title: isEN ? "About & Sources" : "Tentang & Sumber",
                                value: "v3.9.0"
                            ) {
                                settingsPath = [.about]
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
                    .padding(.bottom, 102)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .onReceive(NotificationCenter.default.publisher(for: .quranActiveTabReselected)) { note in
                    guard (note.userInfo?["index"] as? Int) == 3 else { return }
                    QuranHaptics.selection()
                    if !settingsPath.isEmpty {
                        withAnimation(QuranLiquidSpring.viscous) {
                            settingsPath.removeAll()
                            store.isInsideSettingsSubpage = false
                        }
                    } else {
                        withAnimation(QuranLiquidSpring.viscous) {
                            settingsScrollProxy.scrollTo("settings-root-top", anchor: .top)
                        }
                    }
                }
                .quranStatusBarScrollBlur()
                }

                // Floating Top-Corner Native iOS 26 / 27 Liquid Glass Title Bar
                settingsRootGlassContainer {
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
                SettingsSubpageHostView(
                    subpage: subpage,
                    onResetRootPath: {
                        settingsPath.removeAll()
                        store.isInsideSettingsSubpage = false
                    }
                )
                .environmentObject(repository)
                .environmentObject(store)
                .environmentObject(audio)
                .environmentObject(qiblaService)
                .toolbar(.hidden, for: .navigationBar)
                .toolbar(.hidden, for: .tabBar)
                .quranEnableNativeSwipeBack()
            }
        }
        .onAppear {
            store.isInsideSettingsSubpage = !settingsPath.isEmpty
            if settingsPath.isEmpty {
                QuranTabBarAnimator.forceRevealActiveTabBar(animated: false)
            }
            Task { await audio.refreshOfflineInventory() }
        }
        .onChange(of: settingsPath) { _, newPath in
            store.isInsideSettingsSubpage = !newPath.isEmpty
            if newPath.isEmpty && store.selectedTab == .settings {
                QuranTabBarAnimator.forceRevealActiveTabBar(animated: true)
            }
        }
        .onChange(of: store.selectedTab) { _, tab in
            if tab == .settings && settingsPath.isEmpty {
                store.isInsideSettingsSubpage = false
                QuranTabBarAnimator.forceRevealActiveTabBar(animated: true)
            }
        }
    }

    @ViewBuilder
    private func settingsRootGlassContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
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
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Dedicated Full-Bleed Subpage Host (Own Namespace, True Edge-to-Edge Bottom Bezel Scrolling — Zero Cut-Off!)

private struct SettingsSubpageHostView: View {
    @EnvironmentObject private var repository: QuranRepository
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @EnvironmentObject private var qiblaService: QuranQiblaService
    @ObservedObject private var cloudSync = QuranCloudSyncService.shared
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss

    @Namespace private var localModeNamespace
    @Namespace private var localSpeedNamespace

    let subpage: SettingsSubpage
    let onResetRootPath: () -> Void

    @State private var showResetConfirm: Bool = false
    @State private var showClearAllAudioConfirm: Bool = false
    @State private var reportCategory: IssueReportCategory = .uiBug
    @State private var reportContextText: String = ""
    @State private var reportMessageText: String = ""
    @State private var includeDiagnostics: Bool = true
    @State private var savedReports: [SavedIssueReportEntry] = []
    @FocusState private var isReportFieldFocused: Bool

    private var isDarkResolved: Bool {
        (appearance.preferredColorScheme ?? systemScheme) == .dark
    }

    private func pageTitle(isEN: Bool) -> String {
        switch subpage {
        case .appearance: return isEN ? "Appearance & Language" : "Tampilan & Bahasa"
        case .reading: return isEN ? "Reading & Typography" : "Bacaan & Tipografi"
        case .audio: return isEN ? "Audio & Offline Downloads" : "Audio & Unduhan Offline"
        case .prayerAndHijri: return isEN ? "Prayer, Alerts & Hijri" : "Sholat, Notifikasi & Hijriah"
        case .widgetsAndGoals: return isEN ? "Widgets & Reading Goals" : "Widget & Target Baca"
        case .iCloudSync: return isEN ? "Native iCloud Sync" : "Sinkronisasi iCloud"
        case .reportIssue: return isEN ? "Report an Issue" : "Laporkan Masalah"
        case .about: return isEN ? "About & Sources" : "Tentang & Sumber"
        }
    }

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    switch subpage {
                    case .appearance:
                        appearanceCard(isEN: isEN)
                        languageCard
                    case .reading:
                        typographyCard(isEN: isEN)
                    case .audio:
                        audioAndDownloadsCard(isEN: isEN)
                    case .prayerAndHijri:
                        prayerCard(isEN: isEN)
                        hijriSettingsCard(isEN: isEN)
                    case .widgetsAndGoals:
                        khatamGoalCard(isEN: isEN)
                    case .iCloudSync:
                        iCloudSyncCard(isEN: isEN)
                    case .reportIssue:
                        reportIssueCard(isEN: isEN)
                    case .about:
                        aboutCard(isEN: isEN)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 62)
                .padding(.bottom, max(76, QuranDeviceMetrics.rawBottomInset + 46))
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.interactively)
            .ignoresSafeArea(edges: .bottom)
            .quranStatusBarScrollBlur()

            // Floating Native iOS 26 / 27 Liquid Glass Back Orb + Title Capsule
            subpageGlassHeaderContainer {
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

                    Text(pageTitle(isEN: isEN))
                        .font(.system(size: 15.5, weight: .semibold))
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
        .ignoresSafeArea(edges: .bottom)
        .onAppear {
            if subpage == .reportIssue {
                loadSavedIssueReports()
            }
            if subpage == .audio {
                Task { await audio.refreshOfflineInventory() }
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
        .confirmationDialog(
            isEN ? "Remove all downloaded offline audio?" : "Hapus semua audio offline yang telah diunduh?",
            isPresented: $showClearAllAudioConfirm,
            titleVisibility: .visible
        ) {
            Button(L.deleteLabel(lang), role: .destructive) {
                Task {
                    await audio.clearAudioCache()
                    store.showToast(L.toastCacheCleared(lang))
                }
            }
            Button(L.cancelLabel(lang), role: .cancel) {}
        }
    }

    @ViewBuilder
    private func subpageGlassHeaderContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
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

    // MARK: - 1. Appearance & Language

    private func appearanceCard(isEN: Bool) -> some View {
        let t = theme.tokens
        let lang = store.language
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
                            .frame(height: 33)
                            .modifier(ActiveGlassPillModifier(isActive: selected, id: "subpageAppearanceSeg", namespace: localModeNamespace))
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

    // MARK: - 2. Reading & Typography (Consistent 3-Way Toggle State + Complete Sliders!)

    private func typographyCard(isEN: Bool) -> some View {
        let t = theme.tokens
        let lang = store.language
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
                // Live Sample Card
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
                                .foregroundStyle(store.showTransliteration ? t.accent : t.secondaryInk.opacity(0.50))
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
                                .foregroundStyle((store.showTranslation || translationOnly) ? t.primaryInk.opacity(0.92) : t.secondaryInk.opacity(0.50))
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

                sliderRow(
                    title: L.arabicSize(lang),
                    valueText: "\(Int(store.arabicFontSize))",
                    value: $store.arabicFontSize,
                    range: 22...46,
                    step: 1,
                    tokens: t
                )

                sliderRow(
                    title: L.arabicSpacing(lang),
                    valueText: "\(Int(store.arabicLineSpacing))",
                    value: $store.arabicLineSpacing,
                    range: 4...22,
                    step: 1,
                    tokens: t
                )

                sliderRow(
                    title: L.translationSize(lang),
                    valueText: String(format: "%.1f", store.translationFontSize),
                    value: $store.translationFontSize,
                    range: 12...20,
                    step: 0.5,
                    tokens: t
                )

                sliderRow(
                    title: isEN ? "Tafsir Text Size" : "Ukuran Teks Tafsir",
                    valueText: String(format: "%.1f", store.tafsirFontSize),
                    value: $store.tafsirFontSize,
                    range: 13...21,
                    step: 0.5,
                    tokens: t
                )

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
                            withAnimation(QuranLiquidSpring.morph) {
                                store.readerDisplayMode = m
                                if m == .translationOnly {
                                    store.showTranslation = true
                                } else {
                                    store.showArabic = true
                                }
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
                        get: { !store.isTranslationOnlyActive },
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
                    title: L.showTranslation(lang),
                    subtitle: L.showTranslationSub(lang),
                    isOn: Binding(
                        get: { store.showTranslation || store.isTranslationOnlyActive },
                        set: { newVal in
                            withAnimation(QuranLiquidSpring.morph) {
                                if !newVal {
                                    store.showArabic = true
                                    if store.readerDisplayMode == .translationOnly {
                                        store.readerDisplayMode = .ayahList
                                    }
                                    store.showTranslation = false
                                } else {
                                    store.showTranslation = true
                                }
                            }
                        }
                    )
                )

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: L.showTranslit(lang),
                    subtitle: L.showTranslitSub(lang),
                    isOn: $store.showTransliteration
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
                                Spacer()
                                if store.selectedTafsirEdition == ed { Image(systemName: "checkmark").foregroundStyle(t.accent) }
                            }
                        }
                    }
                }

                Divider().overlay(t.hairline)

                QuranSettingsMenuRow(
                    title: isEN ? "Hifz / Muraja'ah Blur" : "Mode Hafalan (Hifz / Muraja'ah)",
                    subtitle: isEN ? "Blur verses & tap individual ayahs to test memorization" : "Blur ayat/terjemahan & ketuk per ayat untuk uji hafalan",
                    valueText: store.hifzBlurMode.title(for: lang)
                ) {
                    ForEach(HifzBlurMode.allCases) { hm in
                        Button {
                            QuranHaptics.selection()
                            store.hifzBlurMode = hm
                        } label: {
                            HStack {
                                Text(hm.title(for: lang))
                                Spacer()
                                if store.hifzBlurMode == hm { Image(systemName: "checkmark").foregroundStyle(t.accent) }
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
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    private func sliderRow(
        title: String,
        valueText: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double,
        tokens t: QuranThemeTokens
    ) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(t.primaryInk)
                Spacer()
                Text(valueText)
                    .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(t.accent)
            }
            Slider(value: value, in: range, step: step)
                .tint(t.accent)
        }
    }

    // MARK: - 3. Audio Streaming & Explicit Per-Reciter Offline Downloads

    private func audioAndDownloadsCard(isEN: Bool) -> some View {
        let t = theme.tokens
        let lang = store.language
        let speeds: [Float] = [0.75, 1.0, 1.25, 1.5]

        return VStack(alignment: .leading, spacing: 18) {
            // Playback Preferences
            VStack(alignment: .leading, spacing: 8) {
                sectionTitle(L.secAudio(lang))

                VStack(spacing: 14) {
                    QuranSettingsMenuRow(
                        title: L.defaultReciter(lang),
                        subtitle: isEN ? "Streams online unless downloaded below" : "Streaming online kecuali diunduh di bawah",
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

                    VStack(alignment: .leading, spacing: 8) {
                        Text(isEN ? "Playback Speed" : "Kecepatan Audio")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(t.primaryInk)

                        QuranSegmentedPillTrack {
                            ForEach(speeds, id: \.self) { rate in
                                let active = abs(audio.playbackRate - rate) < 0.01
                                let label = rate == 1.0 ? "1×" : String(format: "%.2g×", rate)
                                Button {
                                    QuranHaptics.selection()
                                    withAnimation(QuranLiquidSpring.morph) {
                                        audio.setPlaybackRate(rate)
                                    }
                                } label: {
                                    Text(label)
                                        .font(.system(size: 12.5, weight: active ? .semibold : .medium).monospacedDigit())
                                        .foregroundStyle(active ? t.primaryInk : t.secondaryInk)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 32)
                                        .modifier(ActiveGlassPillModifier(isActive: active, id: "settingsAudioSpeedSeg", namespace: localSpeedNamespace))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Divider().overlay(t.hairline)

                    QuranSettingsMenuRow(
                        title: isEN ? "Repeat Mode" : "Mode Pengulangan",
                        valueText: audio.repeatMode.title(for: lang)
                    ) {
                        ForEach(AudioRepeatMode.allCases) { rm in
                            Button {
                                QuranHaptics.selection()
                                audio.setRepeatMode(rm)
                            } label: {
                                HStack {
                                    Text(rm.title(for: lang))
                                    if audio.repeatMode == rm { Image(systemName: "checkmark") }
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
                        title: isEN ? "Live Progressive Word Fill" : "Teks Mengalir Sesuai Tempo Audio",
                        subtitle: isEN
                            ? "Illuminates each word progressively in sync with the Qari's voice."
                            : "Mengisi warna huruf perkata secara akurat mengikuti tempo suara Qari.",
                        isOn: $store.audioWordSyncEnabled
                    )
                }
                .padding(16)
                .quranEditorialSurface(cornerRadius: 18)
            }

            // Explicit Per-Reciter Full Offline Download Manager (All 114 Surahs)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    sectionTitle(isEN ? "Offline Audio per Reciter" : "Unduh Offline per Qari (114 Surah)")
                    Spacer()
                    if audio.cacheSizeBytes > 0 {
                        Text(audio.formattedCacheSize)
                            .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .padding(.trailing, 4)
                    }
                }

                VStack(spacing: 0) {
                    ForEach(Array(QuranReciter.allCases.enumerated()), id: \.element.id) { idx, qari in
                        reciterOfflineDownloadRow(qari: qari, tokens: t, lang: lang, isEN: isEN)

                        if idx < QuranReciter.allCases.count - 1 {
                            Divider().overlay(t.hairline).padding(.horizontal, 16)
                        }
                    }
                }
                .quranEditorialSurface(cornerRadius: 20)

                Text(
                    isEN
                        ? "Recitation streams online by default to save iPhone storage. Download all 114 Surahs for a reciter above, or touch and hold the audio pillbar while listening to download an individual Surah."
                        : "Audio murattal diputar secara online (streaming) secara bawaan agar hemat penyimpanan. Unduh penuh 114 Surah per Qari di atas, atau tahan (hold) pillbar audio saat memutar ayat untuk mengunduh Surah tertentu saja."
                )
                .font(.system(size: 12))
                .foregroundStyle(t.secondaryInk)
                .lineSpacing(3.2)
                .padding(.horizontal, 4)
                .padding(.top, 2)

                if audio.cacheSizeBytes > 0 {
                    Button {
                        QuranHaptics.light()
                        showClearAllAudioConfirm = true
                    } label: {
                        HStack(spacing: 6) {
                            QuranRoundedIcon(glyph: .trashBin, size: 13)
                            Text(isEN ? "Remove All Offline Downloads (\(audio.formattedCacheSize))" : "Hapus Semua Unduhan Offline (\(audio.formattedCacheSize))")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundStyle(Color(red: 0.86, green: 0.27, blue: 0.25))
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .quranEditorialSurface(cornerRadius: 14)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }
            }
        }
    }

    private func reciterOfflineDownloadRow(
        qari: QuranReciter,
        tokens t: QuranThemeTokens,
        lang: AppLanguage,
        isEN: Bool
    ) -> some View {
        let dlState = audio.reciterDownloads[qari]
        let isDownloading = (dlState?.isDownloading == true)
        let doneSurahs = audio.downloadedSurahCount(for: qari)
        let recBytes = audio.bytesByReciter[qari] ?? 0
        let isCompleteAll = (doneSurahs >= 114)
        let statusLine: String = {
            if let dlState, dlState.isDownloading {
                let pct = Int((dlState.fraction * 100.0).rounded())
                return isEN
                    ? "Downloading Surah \(dlState.currentSurahNumber)/114 · \(pct)%"
                    : "Mengunduh Surah \(dlState.currentSurahNumber)/114 · \(pct)%"
            }
            if isCompleteAll {
                return isEN
                    ? "All 114 Surahs offline · \(audio.formattedSize(for: qari))"
                    : "114 Surah tersimpan offline · \(audio.formattedSize(for: qari))"
            }
            if doneSurahs > 0 || recBytes > 0 {
                return isEN
                    ? "\(doneSurahs) / 114 Surahs offline · \(audio.formattedSize(for: qari))"
                    : "\(doneSurahs) / 114 Surah offline · \(audio.formattedSize(for: qari))"
            }
            return isEN ? "Online streaming · \(qari.styleNote(for: lang))" : "Streaming online · \(qari.styleNote(for: lang))"
        }()

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 11) {
                Button {
                    QuranHaptics.selection()
                    withAnimation(QuranLiquidSpring.morph) {
                        store.selectedReciter = qari
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 2.5) {
                        HStack(spacing: 6) {
                            Text(qari.name)
                                .font(.system(size: 14.5, weight: .semibold))
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)

                            if store.selectedReciter == qari {
                                Image(systemName: "speaker.wave.2.circle.fill")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                    .accessibilityLabel(isEN ? "Selected reciter" : "Qari terpilih")
                            }
                        }

                        Text(statusLine)
                            .font(.system(size: 11.5).monospacedDigit())
                            .foregroundStyle(isDownloading || isCompleteAll ? t.accent : t.secondaryInk)
                            .lineLimit(1)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer(minLength: 8)

                if isDownloading {
                    Button {
                        QuranHaptics.light()
                        audio.cancelReciterDownload(qari)
                    } label: {
                        HStack(spacing: 4.5) {
                            Image(systemName: "stop.fill")
                                .font(.system(size: 9.5, weight: .bold))
                            Text(L.cancelLabelShort(lang))
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(t.primaryInk)
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .quranGlassCapsule(interactive: true)
                    }
                    .buttonStyle(.plain)
                } else {
                    HStack(spacing: 7) {
                        if !isCompleteAll {
                            Button {
                                QuranHaptics.selection()
                                audio.downloadAllSurahs(for: qari)
                            } label: {
                                HStack(spacing: 4.5) {
                                    Image(systemName: "arrow.down.circle")
                                        .font(.system(size: 12.5, weight: .semibold))
                                    Text(doneSurahs > 0 ? (isEN ? "Resume" : "Lanjut") : (isEN ? "Download" : "Unduh"))
                                        .font(.system(size: 12, weight: .semibold))
                                }
                                .foregroundStyle(t.accent)
                                .padding(.horizontal, 12)
                                .frame(height: 32)
                                .quranGlassCapsule(prominentTint: t.accent.opacity(0.16), interactive: true)
                            }
                            .buttonStyle(.plain)
                        } else {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(t.accent)
                        }

                        if doneSurahs > 0 || recBytes > 0 {
                            Button {
                                QuranHaptics.light()
                                Task {
                                    await audio.removeOfflineReciter(qari)
                                    store.showToast(isEN ? "Removed \(qari.shortName) offline audio" : "Audio offline \(qari.shortName) dihapus")
                                }
                            } label: {
                                QuranRoundedIcon(glyph: .trashBin, size: 12.5)
                                    .foregroundStyle(t.secondaryInk)
                                    .frame(width: 32, height: 32)
                                    .contentShape(Circle())
                                    .quranGlassOrb(interactive: true)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(L.deleteLabel(lang))
                        }
                    }
                }
            }

            if let dlState, dlState.isDownloading {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(t.insetSurface)
                        Capsule()
                            .fill(t.accent)
                            .frame(width: max(8, geo.size.width * min(1.0, max(0.0, dlState.fraction))))
                            .animation(QuranLiquidSpring.morph, value: dlState.fraction)
                    }
                }
                .frame(height: 4.5)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13.5)
    }

    // MARK: - 4. Prayer, Alerts & Hijri

    private func prayerCard(isEN: Bool) -> some View {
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
                    title: isEN ? "Dynamic Island & Lock Screen" : "Dynamic Island & Layar Kunci",
                    subtitle: isEN
                        ? "Live ticking next-prayer countdown on Lock Screen & Dynamic Island"
                        : "Hitung mundur waktu sholat berikutnya secara live di Dynamic Island & Layar Kunci",
                    isOn: $store.prayerLiveActivityEnabled
                )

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

    private func hijriSettingsCard(isEN: Bool) -> some View {
        let t = theme.tokens
        let lang = store.language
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

    // MARK: - 5. Widgets & Reading Goals (Liquid Glass Steppers, Zero Misplaced Duplicates!)

    private func khatamGoalCard(isEN: Bool) -> some View {
        let t = theme.tokens
        let lang = store.language
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle(L.secGoal(lang))

            VStack(spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.dailyGoal(lang))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Text(L.pagesPerDay(lang, store.dailyPageGoal))
                            .font(.system(size: 12).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }

                    Spacer()

                    HStack(spacing: 8) {
                        Button {
                            guard store.dailyPageGoal > 1 else { return }
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                store.dailyPageGoal -= 1
                            }
                        } label: {
                            Image(systemName: "minus")
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundStyle(store.dailyPageGoal > 1 ? t.primaryInk : t.secondaryInk.opacity(0.35))
                                .frame(width: 34, height: 34)
                                .contentShape(Circle())
                                .quranGlassOrb(interactive: true)
                        }
                        .buttonStyle(.plain)
                        .disabled(store.dailyPageGoal <= 1)

                        Text("\(store.dailyPageGoal)")
                            .font(.system(size: 15, weight: .bold).monospacedDigit())
                            .foregroundStyle(t.accent)
                            .frame(minWidth: 28)
                            .contentTransition(.numericText())

                        Button {
                            guard store.dailyPageGoal < 40 else { return }
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                store.dailyPageGoal += 1
                            }
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundStyle(store.dailyPageGoal < 40 ? t.primaryInk : t.secondaryInk.opacity(0.35))
                                .frame(width: 34, height: 34)
                                .contentShape(Circle())
                                .quranGlassOrb(interactive: true)
                        }
                        .buttonStyle(.plain)
                        .disabled(store.dailyPageGoal >= 40)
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
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // MARK: - 5B. Native Apple iCloud Sync Subpage

    private func iCloudSyncCard(isEN: Bool) -> some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 13) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(t.accent.opacity(0.14))
                            .frame(width: 44, height: 44)
                        Image(systemName: cloudSync.isICloudAccountSignedIn ? "icloud.fill" : "icloud")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(t.accent)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(isEN ? "Native Apple iCloud" : "Apple iCloud Bawaan")
                            .font(.system(size: 15.5, weight: .bold))
                            .foregroundStyle(t.primaryInk)
                        Text(cloudSync.statusSubtitle(isEN: isEN, syncEnabled: store.iCloudSyncEnabled))
                            .font(.system(size: 12))
                            .foregroundStyle(t.secondaryInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: isEN ? "Sync Across Devices" : "Sinkronkan Antar Perangkat",
                    subtitle: isEN
                        ? "Keeps Last Read, Khatam progress, Bookmarks, Highlights, Journal Notes, Mood Trail, Fasting & Agenda in sync privately via your Apple ID."
                        : "Menjaga Terakhir Baca, Khatam, Penanda, Sorotan, Catatan Jurnal, Jejak Mood, Puasa & Agenda tetap sinkron secara privat di akun Apple ID kamu.",
                    isOn: $store.iCloudSyncEnabled
                )

                Divider().overlay(t.hairline)

                Button {
                    QuranHaptics.selection()
                    cloudSync.manualSyncNow()
                } label: {
                    HStack(spacing: 7) {
                        if cloudSync.isSyncing {
                            ProgressView().controlSize(.small).tint(t.accent)
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        Text(isEN ? "Sync Now" : "Sinkronkan Sekarang")
                            .font(.system(size: 13.5, weight: .semibold))
                    }
                    .foregroundStyle(t.accent)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .quranGlassCapsule(prominentTint: t.accent.opacity(0.14), interactive: true)
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)

            VStack(alignment: .leading, spacing: 10) {
                sectionTitle(isEN ? "iOS System Integrations" : "Integrasi Sistem iPhone")

                VStack(alignment: .leading, spacing: 12) {
                    integrationInfoRow(
                        icon: "magnifyingglass",
                        title: "iPhone Spotlight",
                        subtitle: isEN
                            ? "Search any Surah, Ayat Kursi, saved Bookmark, Highlight, or Journal Note directly from your iPhone Home Screen."
                            : "Cari Surah, Ayat Kursi, Penanda, Sorotan, atau Catatan Jurnal langsung dari layar pencarian Spotlight iPhone.",
                        tokens: t
                    )
                    Divider().overlay(t.hairline)
                    integrationInfoRow(
                        icon: "sparkles",
                        title: "Siri & Shortcuts",
                        subtitle: isEN
                            ? "Ready in Apple Shortcuts & Siri: Continue Last Read, Open Surah, Play Murattal, Next Prayer Time & Hifz Blur Mode."
                            : "Tersedia otomatis di aplikasi Pintasan (Shortcuts) & Siri: Lanjut Ngaji, Buka Surah, Putar Murattal, Jadwal Sholat & Mode Hifz.",
                        tokens: t
                    )
                    Divider().overlay(t.hairline)
                    integrationInfoRow(
                        icon: "capsule.portrait",
                        title: "Dynamic Island & Live Activity",
                        subtitle: isEN
                            ? "Displays live Murattal recitation progress and ticking Next Prayer countdown on Dynamic Island & Lock Screen."
                            : "Menampilkan progres ayat Murattal yang sedang diputar serta hitung mundur waktu sholat di Dynamic Island & Layar Kunci.",
                        tokens: t
                    )
                }
                .padding(16)
                .quranEditorialSurface(cornerRadius: 18)
            }
        }
    }

    private func integrationInfoRow(icon: String, title: String, subtitle: String, tokens t: QuranThemeTokens) -> some View {
        HStack(alignment: .top, spacing: 11) {
            Image(systemName: icon)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(t.accent)
                .frame(width: 30, height: 30)
                .background(t.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2.5) {
                Text(title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(t.primaryInk)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(2.5)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - 6. About & Verified Scholarly Sources

    private func aboutCard(isEN: Bool) -> some View {
        let t = theme.tokens
        let lang = store.language

        return VStack(alignment: .leading, spacing: 18) {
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
                        edition: "Hisnul Muslim · Forced-Aligned Murattal",
                        archive: "Quran.com Audio · Kemenag / MWL",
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

            VStack(alignment: .leading, spacing: 8) {
                sectionTitle(L.secAbout(lang))

                VStack(alignment: .leading, spacing: 12) {
                    infoRow(label: L.versionLabel(lang), value: "3.8.0")
                    Divider().overlay(t.hairline)
                    infoRow(label: L.createdByLabel(lang), value: L.authorName)
                    Divider().overlay(t.hairline)
                    Button {
                        QuranHaptics.selection()
                        onResetRootPath()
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

    // MARK: - 7. Report an Issue & Feedback Subpage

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
            lines.append("App: Al-Qur'an v3.9.0 (Build 29)")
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
        let trimmedMsg = reportMessageText.trimmingCharacters(in: .whitespacesAndNewlines)
        let canSubmit = !trimmedMsg.isEmpty
        let contextQuickTags: [String] = {
            var base = isEN
                ? ["Read", "Reader", "Audio", "Prayer", "Fasting", "Agenda", "Journal", "Settings"]
                : ["Baca", "Ayat/Mushaf", "Audio", "Sholat", "Puasa", "Agenda", "Jurnal", "Pengaturan"]
            if let lr = store.lastRead {
                base.insert("QS \(lr.surahNumber):\(lr.ayahNumber)", at: 0)
            }
            return base
        }()
        let cols = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

        return VStack(alignment: .leading, spacing: 16) {
            // 1. Editorial Support Header Card
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(t.accent.opacity(0.13))
                        .frame(width: 40, height: 40)
                    Image(systemName: "envelope.badge.shield.half.filled")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(t.accent)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(isEN ? "Direct Bug & Feedback Desk" : "Laporan Bug & Masukan Langsung")
                        .font(.system(size: 14.5, weight: .bold))
                        .foregroundStyle(t.primaryInk)
                    Text(
                        isEN
                            ? "Spot a visual glitch, audio sync issue, script typo, or have an idea? Send it straight to the developer — a backup copy is also saved locally."
                            : "Menemukan tampilan kurang rapi, sinkronisasi audio, koreksi teks, atau punya ide fitur? Kirim langsung ke pengembang — salinannya juga otomatis tersimpan."
                    )
                    .font(.system(size: 12))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(2.6)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(15)
            .quranEditorialSurface(cornerRadius: 18)

            // 2. Icon-Badged Category Grid
            VStack(alignment: .leading, spacing: 8) {
                sectionTitle(isEN ? "What is this about?" : "Pilih Kategori")

                LazyVGrid(columns: cols, spacing: 8) {
                    ForEach(IssueReportCategory.allCases) { cat in
                        let selected = (reportCategory == cat)
                        Button {
                            QuranHaptics.selection()
                            withAnimation(QuranLiquidSpring.morph) {
                                reportCategory = cat
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: cat.systemIcon)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(selected ? t.primaryButtonLabel : t.accent)
                                    .frame(width: 24, height: 24)
                                    .background(
                                        selected ? Color.white.opacity(0.18) : t.accent.opacity(0.12),
                                        in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    )

                                Text(cat.title(isEN: isEN))
                                    .font(.system(size: 12.5, weight: selected ? .semibold : .medium))
                                    .foregroundStyle(selected ? t.primaryButtonLabel : t.primaryInk)
                                    .lineLimit(1)

                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 10)
                            .frame(height: 40)
                            .background(
                                selected ? t.accent : t.elevatedSurface,
                                in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .strokeBorder(selected ? Color.clear : t.hairline, lineWidth: 0.75)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // 3. Where & What Happened Composer
            VStack(alignment: .leading, spacing: 8) {
                sectionTitle(isEN ? "Where & Details" : "Lokasi Halaman & Detail")

                VStack(alignment: .leading, spacing: 12) {
                    // Quick One-Tap Context Chips
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(contextQuickTags, id: \.self) { chip in
                                let isPicked = reportContextText.localizedCaseInsensitiveContains(chip)
                                Button {
                                    QuranHaptics.selection()
                                    if isPicked {
                                        reportContextText = reportContextText
                                            .replacingOccurrences(of: chip, with: "")
                                            .trimmingCharacters(in: CharacterSet(charactersIn: " ·,"))
                                    } else if reportContextText.trimmingCharacters(in: .whitespaces).isEmpty {
                                        reportContextText = chip
                                    } else {
                                        reportContextText += " · \(chip)"
                                    }
                                } label: {
                                    Text(chip)
                                        .font(.system(size: 11.5, weight: isPicked ? .semibold : .medium))
                                        .foregroundStyle(isPicked ? t.accent : t.secondaryInk)
                                        .padding(.horizontal, 10)
                                        .frame(height: 27)
                                        .background(
                                            isPicked ? t.accent.opacity(0.14) : t.insetSurface,
                                            in: Capsule()
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(t.secondaryInk)

                        TextField(
                            isEN ? "Screen or Surah / Verse (optional)" : "Halaman atau Surah / Ayat (opsional)",
                            text: $reportContextText
                        )
                        .font(.system(size: 13.5))
                        .foregroundStyle(t.primaryInk)
                        .focused($isReportFieldFocused)

                        if !reportContextText.isEmpty {
                            Button {
                                reportContextText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 13))
                                    .foregroundStyle(t.secondaryInk.opacity(0.6))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Divider().overlay(t.hairline)

                    ZStack(alignment: .topLeading) {
                        if reportMessageText.isEmpty {
                            Text(
                                isEN
                                    ? "Describe what happened, what felt off, or how you'd like it improved…"
                                    : "Tulis detail kendala yang dialami, bagian yang terasa kurang pas, atau usulan perbaikan…"
                            )
                            .font(.system(size: 14))
                            .foregroundStyle(t.secondaryInk.opacity(0.62))
                            .padding(.top, 8)
                            .padding(.leading, 4)
                            .allowsHitTesting(false)
                        }

                        TextEditor(text: $reportMessageText)
                            .font(.system(size: 14))
                            .foregroundStyle(t.primaryInk)
                            .scrollContentBackground(.hidden)
                            .focused($isReportFieldFocused)
                            .frame(minHeight: 134)
                    }

                    HStack {
                        Text("\(trimmedMsg.count) \(isEN ? "chars" : "karakter")")
                            .font(.system(size: 11, weight: .medium).monospacedDigit())
                            .foregroundStyle(t.secondaryInk.opacity(0.68))

                        Spacer()

                        if !reportMessageText.isEmpty {
                            Button {
                                QuranHaptics.light()
                                reportMessageText = ""
                            } label: {
                                Text(isEN ? "Clear" : "Bersihkan")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Divider().overlay(t.hairline)

                    QuranToggleRow(
                        title: isEN ? "Attach Technical Snapshot" : "Sertakan Diagnostik Perangkat",
                        subtitle: isEN ? "App version, iOS, theme & active reader mode" : "Versi aplikasi, iOS, tema & mode baca aktif",
                        isOn: $includeDiagnostics
                    )

                    if includeDiagnostics {
                        HStack(spacing: 6) {
                            Image(systemName: "cpu")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(t.accent)
                            Text("v3.9.0 · \(UIDevice.current.systemName) \(UIDevice.current.systemVersion) · \(store.effectiveTheme.title(for: store.language)) · \(store.readerDisplayMode.title(for: store.language))")
                                .font(.system(size: 11, weight: .medium).monospacedDigit())
                                .foregroundStyle(t.secondaryInk)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(t.insetSurface.opacity(0.75), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
                .padding(15)
                .quranEditorialSurface(cornerRadius: 18)
            }

            // 4. Primary Send via Mail & Secondary Share / Copy Actions
            HStack(spacing: 10) {
                Button {
                    guard canSubmit else { return }
                    isReportFieldFocused = false
                    quranDismissKeyboard()
                    let reportBody = formattedIssueReportBody(isEN: isEN)
                    let subject = "[Al-Qur'an v3.9.0] \(reportCategory.title(isEN: true))"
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
                    store.showSavedFeedback(isEN ? "Report ready to send" : "Laporan siap dikirim")
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "paperplane.fill")
                            .font(.system(size: 12.5, weight: .semibold))
                        Text(isEN ? "Send via Mail" : "Kirim Laporan")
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
                    let subject = "[Al-Qur'an v3.9.0] \(reportCategory.title(isEN: true))"
                    let reportBody = formattedIssueReportBody(isEN: isEN)
                    recordLocalReportEntry()
                    UIPasteboard.general.string = "\(subject)\n\n\(reportBody)"
                    QuranShareCardRenderer.presentSystemShare(items: ["\(subject)\n\n\(reportBody)"])
                    reportMessageText = ""
                    reportContextText = ""
                    QuranHaptics.success()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 12.5, weight: .semibold))
                        Text(isEN ? "Share / Copy" : "Bagikan / Salin")
                            .font(.system(size: 13.5, weight: .semibold))
                    }
                    .foregroundStyle(canSubmit ? t.primaryInk : t.secondaryInk.opacity(0.5))
                    .padding(.horizontal, 15)
                    .frame(height: 44)
                    .quranGlassCapsule(interactive: true)
                }
                .buttonStyle(.plain)
                .disabled(!canSubmit)
            }

            // 5. Saved Report History with Copy & Delete Controls
            if !savedReports.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        sectionTitle(isEN ? "Saved Reports" : "Riwayat Laporan Tersimpan")
                        Spacer()
                        Button {
                            QuranHaptics.light()
                            withAnimation(QuranLiquidSpring.morph) {
                                persistSavedIssueReports([])
                            }
                        } label: {
                            Text(isEN ? "Clear All" : "Hapus Semua")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                        }
                        .buttonStyle(.plain)
                    }

                    VStack(spacing: 0) {
                        ForEach(Array(savedReports.enumerated()), id: \.element.id) { idx, item in
                            let cat = IssueReportCategory(rawValue: item.categoryRaw) ?? .uiBug
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: cat.systemIcon)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(t.accent)
                                    .frame(width: 26, height: 26)
                                    .background(t.accent.opacity(0.11), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    .padding(.top, 1)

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

                                HStack(spacing: 5) {
                                    Button {
                                        UIPasteboard.general.string = item.message
                                        QuranHaptics.light()
                                        store.showToast(L.toastCopied(store.language))
                                    } label: {
                                        QuranRoundedIcon(glyph: .copyStack, size: 12)
                                            .foregroundStyle(t.secondaryInk)
                                            .frame(width: 28, height: 28)
                                            .background(t.insetSurface, in: Circle())
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        QuranHaptics.light()
                                        withAnimation(QuranLiquidSpring.morph) {
                                            let next = savedReports.filter { $0.id != item.id }
                                            persistSavedIssueReports(next)
                                        }
                                    } label: {
                                        QuranRoundedIcon(glyph: .trashBin, size: 11.5)
                                            .foregroundStyle(t.secondaryInk.opacity(0.8))
                                            .frame(width: 28, height: 28)
                                            .background(t.insetSurface, in: Circle())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)

                            if idx < savedReports.count - 1 {
                                Divider().overlay(t.hairline).padding(.horizontal, 14)
                            }
                        }
                    }
                    .quranEditorialSurface(cornerRadius: 16)
                }
            }
        }
    }
}
