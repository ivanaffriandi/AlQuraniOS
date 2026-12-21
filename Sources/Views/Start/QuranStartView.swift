import SwiftUI

// MARK: - Pure Animated Minimalist Start Page (7 Official Languages, Device Locale Auto-Select, Official Basmalah & iCloud Recovery!)

struct QuranStartView: View {
    @EnvironmentObject private var store: QuranStore
    @ObservedObject private var cloudSync = QuranCloudSyncService.shared
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranAppearance) private var appearance
    @Environment(\.colorScheme) private var systemScheme

    @Namespace private var themeRingNamespace

    @State private var showTopBar: Bool = false
    @State private var showCalligraphy: Bool = false
    @State private var showBottomControls: Bool = false
    @State private var isLaunching: Bool = false
    @State private var showBismillahInterlude: Bool = false
    @State private var fadeOutBismillah: Bool = false
    @State private var showRecoveryPromptSheet: Bool = false
    @State private var didCheckCloudBackupOnStart: Bool = false
    @State private var breatheStartHorizon: Bool = false
    @State private var isThemePaletteOpen: Bool = false

    let onContinue: () -> Void

    private var isDarkResolved: Bool {
        systemScheme == .dark
    }

    var body: some View {
        let t = theme.tokens
        let isDark = isDarkResolved
        let lang = store.language

        ZStack {
            QuranLiquidCanvas(readingFocus: false)
                .animation(.easeInOut(duration: 0.45), value: store.selectedTheme)
                .animation(.easeInOut(duration: 0.36), value: isDark)

            // Unified Optical Natural Horizon Backdrop for ALL 11 Themes (0.0% Continuous CPU!)
            ZStack {
                QuranThemeHorizonPreview(
                    edition: store.selectedTheme,
                    isDark: isDark,
                    fullScreenBackdrop: true
                )
                .id("start-horizon-\(store.selectedTheme.rawValue)-\(isDark)")
                .transition(.opacity)

                GeometryReader { geo in
                    let r = max(geo.size.width * 0.86, geo.size.height * 0.46)
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    t.softGold.opacity(isDark ? 0.10 : 0.08),
                                    t.accent.opacity(isDark ? 0.04 : 0.03),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 8,
                                endRadius: r * 0.5
                            )
                        )
                        .frame(width: r, height: r)
                        .position(x: geo.size.width * 0.5, y: geo.size.height * 0.86)
                        .scaleEffect(breatheStartHorizon ? 1.07 : 0.94)
                        .opacity(breatheStartHorizon ? 0.90 : 0.50)
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .animation(.easeInOut(duration: 0.42), value: store.selectedTheme)
            .animation(.easeInOut(duration: 0.36), value: isDark)

            VStack(spacing: 0) {
                // Symmetrical Minimal Top Bar: [ Circular iCloud Restore Orb ] · Spacer · [ 7-Language Picker Orb ]
                topUtilityBar(tokens: t, isDark: isDark, lang: lang)
                    .padding(.top, 10)
                    .opacity(showTopBar && !isLaunching ? 1 : 0)
                    .offset(y: showTopBar ? 0 : -8)

                Spacer(minLength: 32)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if isThemePaletteOpen {
                            QuranHaptics.light()
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                isThemePaletteOpen = false
                            }
                        }
                    }

                // Pure Animated Centerpiece Calligraphy
                TimelineView(.animation) { timeline in
                    let phase = timeline.date.timeIntervalSinceReferenceDate
                    let floatY = CGFloat(sin(phase * 1.15)) * 2.8
                    let breathScale = 1.0 + CGFloat(sin(phase * 0.95)) * 0.008

                    VStack(spacing: 10) {
                        Image("ThuluthCalligraphyMark")
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 174)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: isDark
                                        ? [t.primaryInk, t.softGold.opacity(0.92), t.primaryInk]
                                        : [t.primaryInk, t.primaryInk.opacity(0.88)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .shadow(color: t.softGold.opacity(isDark ? 0.18 : 0.08), radius: 16, x: 0, y: 4)
                            .padding(.vertical, 6)
                            .accessibilityLabel("Al-Qur'an al-Karim")
                    }
                    .offset(y: showCalligraphy ? floatY : 16)
                    .scaleEffect(showCalligraphy ? (isLaunching ? 1.04 : breathScale) : 0.91)
                    .blur(radius: showCalligraphy ? (isLaunching ? 4 : 0) : 14)
                    .opacity(showCalligraphy ? (isLaunching ? 0 : 1) : 0)
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
                .onTapGesture {
                    if isThemePaletteOpen {
                        QuranHaptics.light()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            isThemePaletteOpen = false
                        }
                    }
                }
                .animation(QuranLiquidSpring.morph, value: store.selectedTheme)

                Spacer(minLength: 32)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if isThemePaletteOpen {
                            QuranHaptics.light()
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                isThemePaletteOpen = false
                            }
                        }
                    }

                // Automatic Detected iCloud Backup Banner (When Native iCloud Backup Exists!)
                if let detected = cloudSync.discoveredCloudBackup, !cloudSync.hasDismissedOnboardingRestorePrompt {
                    detectedCloudBackupBanner(summary: detected, tokens: t, isDark: isDark, lang: lang)
                        .padding(.bottom, 16)
                        .opacity(showBottomControls && !isLaunching ? 1 : 0)
                        .transition(AnyTransition(.blurReplace).combined(with: .scale(scale: 0.95)))
                }

                // Bottom Controls: Sliding Paper-Swatch Strip + Full Liquid Glass Slider
                bottomControlsSection(tokens: t, isDark: isDark, lang: lang)
                    .padding(.bottom, 16)
                    .opacity(showBottomControls && !isLaunching ? 1 : 0)
                    .offset(y: showBottomControls ? 0 : 16)
            }
            .padding(.horizontal, 26)
            .allowsHitTesting(!isLaunching)

            // Post-Slide Official Localized Basmalah Greeting (Exact Official QS. 1:1 in All 7 Languages!)
            if showBismillahInterlude {
                Text(L.startBismillahTranslated(lang))
                    .font(.system(size: 16, weight: .regular))
                    .tracking(0.1)
                    .lineSpacing(4.8)
                    .foregroundStyle(t.primaryInk.opacity(isDark ? 0.94 : 0.88))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 312)
                    .padding(.horizontal, 26)
                    .opacity(fadeOutBismillah ? 0 : 1)
                    .scaleEffect(fadeOutBismillah ? 1.02 : 1.0)
                    .blur(radius: fadeOutBismillah ? 4 : 0)
                    .transition(
                        .asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.96)).combined(with: AnyTransition(.blurReplace)),
                            removal: .opacity
                        )
                    )
                    .allowsHitTesting(false)
            }
        }
        .quranDrawer(isPresented: $showRecoveryPromptSheet) {
            StartICloudRecoveryDrawer(
                onCompletedRestore: {
                    showRecoveryPromptSheet = false
                    triggerBismillahLaunch()
                }
            )
            .environmentObject(store)
        }
        .onAppear {
            AppearanceMode.applyWindowInterfaceStyle(.system)
            runEntranceChoreography()
            guard !didCheckCloudBackupOnStart else { return }
            didCheckCloudBackupOnStart = true
            cloudSync.probeCloudBackupForRecovery()
            if cloudSync.discoveredCloudBackup != nil && !cloudSync.hasDismissedOnboardingRestorePrompt {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
                    if cloudSync.discoveredCloudBackup != nil && !isLaunching {
                        showRecoveryPromptSheet = true
                    }
                }
            }
        }
    }

    private func topUtilityBar(tokens t: QuranThemeTokens, isDark: Bool, lang: AppLanguage) -> some View {
        let restoreLabel = L.m(
            lang,
            en: "Restore from iCloud",
            id: "Pulihkan dari iCloud",
            nl: "Herstel vanuit iCloud",
            fr: "Restaurer depuis iCloud",
            de: "Aus iCloud wiederherstellen",
            zh: "从 iCloud 恢复",
            ja: "iCloudから復元"
        )
        let hasDetectedBackup = (cloudSync.discoveredCloudBackup != nil)

        return HStack(alignment: .center, spacing: 10) {
            // Top-Left Circular Native Liquid Glass iCloud Restore Button (Icon-Only)
            Button {
                QuranHaptics.selection()
                cloudSync.probeCloudBackupForRecovery()
                showRecoveryPromptSheet = true
            } label: {
                Image(systemName: "icloud.and.arrow.down")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(hasDetectedBackup ? t.accent : t.primaryInk)
                    .frame(width: 36, height: 36)
                    .contentShape(Circle())
                    .quranGlassOrb(interactive: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(restoreLabel)

            Spacer()

            // 7-Language Picker Orb (Pre-selected to Device Language on First Open!)
            Menu {
                ForEach(AppLanguage.allCases) { option in
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.morph) {
                            store.language = option
                        }
                    } label: {
                        HStack {
                            Text(option.displayName)
                            if store.language == option {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                Text(lang.shortLabel)
                    .id("lang-orb-\(lang.rawValue)")
                    .font(.system(size: 11.5, weight: .semibold))
                    .tracking(0.3)
                    .foregroundStyle(t.primaryInk)
                    .transition(.blurReplace)
                    .frame(width: 36, height: 36)
                    .contentShape(Circle())
                    .quranGlassOrb(interactive: true)
            }
            .accessibilityLabel(L.secLanguage(lang))
        }
    }

    private func detectedCloudBackupBanner(
        summary: QuranBackupSummary,
        tokens t: QuranThemeTokens,
        isDark: Bool,
        lang: AppLanguage
    ) -> some View {
        Button {
            QuranHaptics.selection()
            showRecoveryPromptSheet = true
        } label: {
            HStack(spacing: 11) {
                Image(systemName: "icloud.and.arrow.down.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(t.accent)
                    .frame(width: 34, height: 34)
                    .background(t.accent.opacity(0.13), in: Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(
                        L.m(
                            lang,
                            en: "iCloud Backup Available",
                            id: "Cadangan iCloud Ditemukan",
                            nl: "iCloud-back-up gevonden",
                            fr: "Sauvegarde iCloud détectée",
                            de: "iCloud-Sicherung gefunden",
                            zh: "检测到 iCloud 备份",
                            ja: "iCloudバックアップが見つかりました"
                        )
                    )
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(t.primaryInk)

                    Text(
                        L.m(
                            lang,
                            en: "Tap to recover your reading progress, notes & highlights",
                            id: "Ketuk untuk memulihkan bacaan, jurnal & sorotan sebelumnya",
                            nl: "Tik om je voortgang, notities & markeringen te herstellen",
                            fr: "Touchez pour restaurer votre progression et vos notes",
                            de: "Tippen, um Lesefortschritt und Notizen wiederherzustellen",
                            zh: "轻点恢复之前的阅读进度、札记与高亮",
                            ja: "タップして以前の読書進捗やノートを復元"
                        )
                    )
                    .font(.system(size: 11.5))
                    .foregroundStyle(t.secondaryInk)
                    .lineLimit(1)
                }

                Spacer(minLength: 4)

                QuranRoundedIcon(glyph: .chevronRight, size: 11, strokeWidth: 2.0)
                    .foregroundStyle(t.accent)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .quranGlassCard(cornerRadius: 18)
        }
        .buttonStyle(.plain)
    }

    private func bottomControlsSection(tokens t: QuranThemeTokens, isDark: Bool, lang: AppLanguage) -> some View {
        let allThemes = QuranAppTheme.allCases
        let topRowThemes = Array(allThemes.prefix(6))
        let bottomRowThemes = Array(allThemes.dropFirst(6))

        return VStack(spacing: 18) {
            // Compact Centered Liquid Glass Theme Pill (Unfolds into a Small Centered 2-Row Horizon Palette on Tap!)
            ZStack {
                if isThemePaletteOpen {
                    VStack(spacing: 11) {
                        Button {
                            QuranHaptics.light()
                            withAnimation(QuranLiquidSpring.islandMorph) {
                                isThemePaletteOpen = false
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Text(store.selectedTheme.title(for: lang))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(t.primaryInk)
                                    .contentTransition(.interpolate)

                                Spacer(minLength: 8)

                                Image(systemName: "chevron.down")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(t.secondaryInk.opacity(0.75))
                                    .frame(width: 22, height: 22)
                                    .background(t.primaryInk.opacity(isDark ? 0.10 : 0.06), in: Circle())
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        VStack(spacing: 9) {
                            HStack(spacing: 11) {
                                ForEach(topRowThemes) { option in
                                    startThemeHorizonDot(option, tokens: t, isDark: isDark, lang: lang)
                                }
                            }
                            HStack(spacing: 11) {
                                ForEach(bottomRowThemes) { option in
                                    startThemeHorizonDot(option, tokens: t, isDark: isDark, lang: lang)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 15)
                    .padding(.vertical, 13)
                    .frame(width: 236)
                    .quranGlassCard(cornerRadius: 24)
                    .shadow(color: Color.black.opacity(isDark ? 0.28 : 0.08), radius: 18, x: 0, y: 8)
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.88, anchor: .bottom)),
                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.90, anchor: .bottom))
                        )
                    )
                } else {
                    Button {
                        QuranHaptics.selection()
                        withAnimation(QuranLiquidSpring.islandMorph) {
                            isThemePaletteOpen = true
                        }
                    } label: {
                        HStack(spacing: 7) {
                            QuranThemeHorizonPreview(edition: store.selectedTheme, isDark: isDark, compact: true)
                                .frame(width: 16, height: 16)
                                .clipShape(Circle())
                                .overlay(
                                    Circle()
                                        .strokeBorder(
                                            Color.white.opacity(isDark ? 0.28 : 0.65),
                                            lineWidth: 0.75
                                        )
                                )

                            Text(store.selectedTheme.startPillTitle(for: lang))
                                .font(.system(size: 12, weight: .semibold))
                                .tracking(-0.1)
                                .foregroundStyle(t.primaryInk)
                                .lineLimit(1)

                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(t.secondaryInk.opacity(0.68))
                        }
                        .padding(.leading, 9)
                        .padding(.trailing, 11)
                        .frame(height: 32)
                        .contentShape(Capsule())
                        .quranGlassCapsule(interactive: true)
                    }
                    .buttonStyle(.plain)
                    .transition(
                        .asymmetric(
                            insertion: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.92)),
                            removal: AnyTransition(.blurReplace).combined(with: .scale(scale: 0.92))
                        )
                    )
                    .accessibilityLabel("\(L.chooseAtmosphere(lang)): \(store.selectedTheme.title(for: lang))")
                }
            }
            .frame(maxWidth: .infinity)

            // Full Liquid Glass Track + Liquid Glass Droplet Arrow Thumb
            QuranLiquidSlideControl(
                title: L.slideToRead(lang),
                labelColor: t.secondaryInk.opacity(0.88),
                shimmerColor: t.primaryInk.opacity(isDark ? 0.88 : 0.76),
                knobFill: isDark ? Color.white.opacity(0.95) : Color.white,
                knobIconColor: isDark ? Color(white: 0.10) : t.primaryInk,
                progressFill: t.primaryInk.opacity(isDark ? 0.11 : 0.06)
            ) {
                isThemePaletteOpen = false
                triggerBismillahLaunch()
            }

            Text(L.copyrightLine)
                .font(.system(size: 10.5, weight: .medium))
                .tracking(0.15)
                .foregroundStyle(t.secondaryInk.opacity(0.56))
        }
    }

    private func startThemeHorizonDot(
        _ option: QuranAppTheme,
        tokens t: QuranThemeTokens,
        isDark: Bool,
        lang: AppLanguage
    ) -> some View {
        let selected = (store.selectedTheme == option)
        return Button {
            QuranHaptics.selection()
            if store.selectedTheme == option {
                withAnimation(QuranLiquidSpring.islandMorph) {
                    isThemePaletteOpen = false
                }
            } else {
                withAnimation(QuranLiquidSpring.islandMorph) {
                    store.selectedTheme = option
                }
            }
        } label: {
            ZStack {
                QuranThemeHorizonPreview(edition: option, isDark: isDark, compact: true)
                    .frame(width: 26, height: 26)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .strokeBorder(
                                selected
                                    ? Color.clear
                                    : (isDark ? Color.white.opacity(0.22) : Color.black.opacity(0.12)),
                                lineWidth: 0.75
                            )
                    )

                if selected {
                    Circle()
                        .strokeBorder(t.primaryInk, lineWidth: 1.85)
                        .frame(width: 31, height: 31)
                        .matchedGeometryEffect(id: "activeStartHorizonRing", in: themeRingNamespace)
                }
            }
            .frame(width: 31, height: 31)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option.title(for: lang))
    }

    private func triggerBismillahLaunch() {
        guard !isLaunching else { return }
        withAnimation(.easeInOut(duration: 0.32)) {
            isLaunching = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
            withAnimation(.spring(duration: 0.65, bounce: 0.0)) {
                showBismillahInterlude = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.58) {
            withAnimation(.easeInOut(duration: 0.30)) {
                fadeOutBismillah = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.86) {
            onContinue()
            QuranCloudSyncService.shared.pullAndMergeFromCloud()
        }
    }

    private func runEntranceChoreography() {
        withAnimation(.easeInOut(duration: 8.2).repeatForever(autoreverses: true)) {
            breatheStartHorizon = true
        }
        withAnimation(QuranLiquidSpring.startReveal.delay(0.04)) {
            showTopBar = true
        }
        withAnimation(.spring(duration: 0.85, bounce: 0.04).delay(0.12)) {
            showCalligraphy = true
        }
        withAnimation(QuranLiquidSpring.startReveal.delay(0.32)) {
            showBottomControls = true
        }
    }
}

// MARK: - Native Liquid Glass Fresh-Install iCloud Recovery Drawer

private struct StartICloudRecoveryDrawer: View {
    @EnvironmentObject private var store: QuranStore
    @ObservedObject private var cloudSync = QuranCloudSyncService.shared
    @Environment(\.quranTheme) private var theme
    @Environment(\.quranDismiss) private var dismiss

    let onCompletedRestore: () -> Void

    var body: some View {
        let t = theme.tokens
        let lang = store.language

        QuranAutosizingSheet(prefersFullWhenRich: false) {
            QuranSheetHeader(
                title: L.m(
                    lang,
                    en: "Restore from iCloud",
                    id: "Pulihkan dari iCloud",
                    nl: "Herstel vanuit iCloud",
                    fr: "Restaurer depuis iCloud",
                    de: "Aus iCloud wiederherstellen",
                    zh: "从 iCloud 恢复数据",
                    ja: "iCloudからデータを復元"
                ),
                onClose: {
                    cloudSync.hasDismissedOnboardingRestorePrompt = true
                    dismiss()
                }
            )
        } content: {
            VStack(alignment: .leading, spacing: 14) {
                if let summary = cloudSync.discoveredCloudBackup {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 11) {
                            Image(systemName: "icloud.fill")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(t.accent)
                                .frame(width: 40, height: 40)
                                .background(t.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                            VStack(alignment: .leading, spacing: 2.5) {
                                Text(
                                    L.m(
                                        lang,
                                        en: "Previous App Data Found",
                                        id: "Data Sebelumnya Ditemukan di iCloud",
                                        nl: "Eerdere app-gegevens gevonden",
                                        fr: "Données précédentes détectées",
                                        de: "Frühere App-Daten gefunden",
                                        zh: "已找到先前的 iCloud 数据",
                                        ja: "以前のiCloudデータが見つかりました"
                                    )
                                )
                                .font(.system(size: 14.5, weight: .bold))
                                .foregroundStyle(t.primaryInk)

                                Text(formattedSummaryText(summary: summary, lang: lang))
                                    .font(.system(size: 12))
                                    .foregroundStyle(t.secondaryInk)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }

                        Button {
                            QuranHaptics.selection()
                            if cloudSync.restoreFromNativeICloudBackup() {
                                onCompletedRestore()
                            }
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "arrow.clockwise.icloud.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                Text(
                                    L.m(
                                        lang,
                                        en: "Restore Detected iCloud Backup",
                                        id: "Pulihkan Cadangan iCloud Ini",
                                        nl: "Herstel deze iCloud-back-up",
                                        fr: "Restaurer cette sauvegarde iCloud",
                                        de: "Diese iCloud-Sicherung wiederherstellen",
                                        zh: "立即恢复此 iCloud 备份",
                                        ja: "このiCloudバックアップを復元"
                                    )
                                )
                                .font(.system(size: 14, weight: .semibold))
                            }
                            .foregroundStyle(t.primaryButtonLabel)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(t.accent, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(16)
                    .quranEditorialSurface(cornerRadius: 18)
                } else {
                    Text(
                        L.m(
                            lang,
                            en: "Used Al-Qur'an before? Restore your previous backup file (.qbackup) directly from iCloud Drive—including Last Read, Khatam progress, Bookmarks, Highlights, Journal Notes, Photos, Fasting & Agenda.",
                            id: "Pernah memakai aplikasi ini sebelumnya? Pulihkan file cadangan (.qbackup) langsung dari iCloud Drive—lengkap dengan Terakhir Baca, Khatam, Penanda, Sorotan, Jurnal, Foto, Puasa & Agenda.",
                            nl: "Eerder deze app gebruikt? Herstel je eerdere back-up (.qbackup) direct vanuit iCloud Drive inclusief notities, markeringen en voortgang.",
                            fr: "Vous avez déjà utilisé l’application ? Restaurez votre sauvegarde (.qbackup) depuis iCloud Drive avec vos notes, surlignages et lectures.",
                            de: "App zuvor genutzt? Stelle deine Sicherung (.qbackup) direkt aus iCloud Drive wieder her—inklusive Lesezeichen, Notizen und Fotos.",
                            zh: "之前使用过本应用？可直接从 iCloud 云盘选择备份文件（.qbackup），完整恢复上次阅读、通读进度、高亮、札记与照片。",
                            ja: "以前このアプリをご利用でしたか？iCloud Driveからバックアップ（.qbackup）を選択して、しおり・進捗・ハイライト・ノート・写真を復元できます。"
                        )
                    )
                    .font(.system(size: 13))
                    .foregroundStyle(t.secondaryInk)
                    .lineSpacing(3.6)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(15)
                    .quranEditorialSurface(cornerRadius: 18)
                }

                Button {
                    QuranHaptics.selection()
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
                        cloudSync.presentRestoreFromICloudDrivePicker { ok in
                            if ok {
                                onCompletedRestore()
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "folder.fill.badge.person.crop")
                            .font(.system(size: 13.5, weight: .semibold))
                        Text(
                            L.m(
                                lang,
                                en: "Choose Backup from iCloud Drive",
                                id: "Pilih File Cadangan dari iCloud Drive",
                                nl: "Kies back-up uit iCloud Drive",
                                fr: "Choisir une sauvegarde sur iCloud Drive",
                                de: "Sicherung aus iCloud Drive wählen",
                                zh: "从 iCloud 云盘选择备份文件",
                                ja: "iCloud Driveからバックアップを選択"
                            )
                        )
                        .font(.system(size: 13.5, weight: .semibold))
                    }
                    .foregroundStyle(t.accent)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .quranGlassCapsule(prominentTint: t.accent.opacity(0.13), interactive: true)
                }
                .buttonStyle(.plain)

                Button {
                    QuranHaptics.light()
                    cloudSync.hasDismissedOnboardingRestorePrompt = true
                    dismiss()
                } label: {
                    Text(
                        L.m(
                            lang,
                            en: "Start Fresh Without Restoring",
                            id: "Mulai Baru Tanpa Memulihkan",
                            nl: "Begin opnieuw zonder herstel",
                            fr: "Commencer à neuf sans restaurer",
                            de: "Neu beginnen ohne Wiederherstellung",
                            zh: "不恢复，全新开始",
                            ja: "復元せずに新しく始める"
                        )
                    )
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(t.secondaryInk)
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 14)
        }
    }

    private func formattedSummaryText(summary: QuranBackupSummary, lang: AppLanguage) -> String {
        var parts: [String] = []
        if let s = summary.lastSurahNumber, let a = summary.lastAyahNumber {
            parts.append("QS \(s):\(a)")
        }
        if summary.readPagesCount > 0 {
            parts.append("\(summary.readPagesCount) \(L.pagesFull(lang))")
        }
        if summary.notesCount > 0 {
            let notesWord = L.m(
                lang,
                en: "notes",
                id: "catatan",
                nl: "notities",
                fr: "notes",
                de: "Notizen",
                zh: "篇札记",
                ja: "件のノート"
            )
            parts.append("\(summary.notesCount) \(notesWord)")
        }
        if summary.highlightsCount > 0 {
            let hlWord = L.m(
                lang,
                en: "highlights",
                id: "sorotan",
                nl: "markeringen",
                fr: "surlignages",
                de: "Markierungen",
                zh: "处高亮",
                ja: "件のハイライト"
            )
            parts.append("\(summary.highlightsCount) \(hlWord)")
        }
        let rel = RelativeDateTimeFormatter()
        rel.unitsStyle = .short
        rel.locale = Locale(identifier: lang.localeIdentifier)
        parts.append(rel.localizedString(for: summary.modifiedAt, relativeTo: Date()))
        return parts.joined(separator: " · ")
    }
}
