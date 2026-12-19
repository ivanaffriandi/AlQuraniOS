import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var audio: QuranAudioPlayer
    @Environment(\.quranTheme) private var theme

    @State private var showResetConfirm: Bool = false

    var body: some View {
        let t = theme.tokens
        ZStack {
            QuranLiquidCanvas()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("pengaturan")
                        .font(.system(size: 22, weight: .semibold))
                        .tracking(-0.4)
                        .foregroundStyle(t.primaryInk)

                    appearanceCard
                    typographyCard
                    audioCard
                    khatamGoalCard
                    aboutCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, audio.hasActiveTrack ? 96 : 28)
                .frame(maxWidth: .infinity, alignment: .leading)
                .containerRelativeFrame(.horizontal)
            }
            .quranStatusBarScrollBlur()
        }
        .confirmationDialog(
            "Reset seluruh progres halaman khatam & streak?",
            isPresented: $showResetConfirm,
            titleVisibility: .visible
        ) {
            Button("reset progres", role: .destructive) {
                store.resetKhatamProgress()
            }
            Button("batal", role: .cancel) {}
        }
    }

    // MARK: - 1. Appearance & Theme (Modeled after noonios StudioControlsView)

    private var appearanceCard: some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle("tampilan & tema")

            Button {
                QuranHaptics.selection()
                store.showThemeSheet = true
            } label: {
                HStack(spacing: 12) {
                    themeMiniSwatch(store.selectedTheme)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.selectedTheme.title)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(t.primaryInk)
                        Text(store.selectedTheme.subtitle)
                            .font(.system(size: 11.5))
                            .foregroundStyle(t.secondaryInk)
                            .lineLimit(1)
                    }

                    Spacer()

                    Text("\(QuranAppTheme.allCases.count)")
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(t.secondaryInk)
                        .padding(.horizontal, 8.5)
                        .padding(.vertical, 3.5)
                        .background(t.insetSurface, in: Capsule())

                    QuranRoundedIcon(glyph: .chevronRight, size: 12.5)
                        .foregroundStyle(t.secondaryInk)
                }
                .padding(15)
                .quranEditorialSurface(cornerRadius: 18)
            }
            .quranElasticCardPress()
        }
    }

    private func themeMiniSwatch(_ appTheme: QuranAppTheme) -> some View {
        let th = appTheme.tokens
        return ZStack {
            if appTheme == .system {
                HStack(spacing: 0) {
                    Color(red: 0.961, green: 0.953, blue: 0.933)
                    Color(red: 0.045, green: 0.050, blue: 0.048)
                }
            } else {
                th.canvas
                if let scenic = appTheme.scenicKind,
                   let img = QuranScenicBackdropCache.previewThumb(for: scenic) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                }
            }
            Circle()
                .fill(appTheme == .system ? Color.gray.opacity(0.6) : th.accent)
                .frame(width: 10, height: 10)
        }
        .frame(width: 38, height: 38)
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(theme.tokens.strongHairline, lineWidth: 0.75)
        )
    }

    // MARK: - 2. Typography & Reading Defaults

    private var typographyCard: some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle("tipografi & bacaan")

            VStack(alignment: .leading, spacing: 14) {
                Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ")
                    .font(store.arabicFontChoice.swiftUIFont(size: store.arabicFontSize))
                    .foregroundStyle(t.primaryInk)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 6)
                    .environment(\.layoutDirection, .rightToLeft)

                Divider().overlay(t.hairline)

                VStack(spacing: 6) {
                    HStack {
                        Text("ukuran huruf arab")
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text("\(Int(store.arabicFontSize))")
                            .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                    }
                    Slider(value: $store.arabicFontSize, in: 22...46, step: 1)
                        .tint(t.accent)
                }

                VStack(spacing: 6) {
                    HStack {
                        Text("ukuran terjemahan")
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Spacer()
                        Text(String(format: "%.1f", store.translationFontSize))
                            .font(.system(size: 12.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(t.accent)
                    }
                    Slider(value: $store.translationFontSize, in: 12...20, step: 0.5)
                        .tint(t.accent)
                }

                Divider().overlay(t.hairline)

                HStack {
                    Text("font arab")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                    Spacer()
                    Picker("Font", selection: $store.arabicFontChoice) {
                        ForEach(ArabicFontChoice.allCases) { choice in
                            Text(choice.title).tag(choice)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(t.accent)
                }

                Divider().overlay(t.hairline)

                HStack {
                    Text("mode baca utama")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                    Spacer()
                    Picker("Mode", selection: $store.readerDisplayMode) {
                        ForEach(ReaderDisplayMode.allCases) { m in
                            Text(m == .ayahList ? "Per Ayat" : "Mushaf Halaman").tag(m)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(t.accent)
                }

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: "tampilkan terjemahan",
                    subtitle: "bahasa indonesia (kemenag ri)",
                    isOn: $store.showTranslation
                )

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: "tampilkan transliterasi latin",
                    subtitle: "tampilkan cara baca di bawah arab",
                    isOn: $store.showTransliteration
                )
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // MARK: - 3. Murattal & Audio Cache

    private var audioCard: some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle("murattal & audio")

            VStack(spacing: 14) {
                HStack {
                    Text("qari default")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(t.primaryInk)
                    Spacer()
                    Picker("Qari", selection: $store.selectedReciter) {
                        ForEach(QuranReciter.allCases) { q in
                            Text(q.name).tag(q)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(t.accent)
                }

                Divider().overlay(t.hairline)

                QuranToggleRow(
                    title: "lanjut surah berikutnya",
                    subtitle: "otomatis putar surah selanjutnya setelah selesai",
                    isOn: $store.autoAdvanceSurah
                )

                Divider().overlay(t.hairline)

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("cache audio offline")
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Text(audio.formattedCacheSize)
                            .font(.system(size: 11.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }
                    Spacer()
                    QuranMicroPill(
                        title: "bersihkan",
                        glyph: .trashBin,
                        isDisabled: audio.cacheSizeBytes == 0
                    ) {
                        Task {
                            await audio.clearAudioCache()
                            store.showToast("cache audio dibersihkan")
                        }
                    }
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // MARK: - 4. Khatam Goal

    private var khatamGoalCard: some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle("target bacaan")

            VStack(spacing: 14) {
                Stepper(value: $store.dailyPageGoal, in: 1...40) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("target harian")
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Text("\(store.dailyPageGoal) halaman per hari")
                            .font(.system(size: 11.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }
                }

                Divider().overlay(t.hairline)

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("progres khatam")
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(t.primaryInk)
                        Text("\(store.readPagesAllTime.count) / 604 halaman · streak \(store.streakDays) hari")
                            .font(.system(size: 11.5).monospacedDigit())
                            .foregroundStyle(t.secondaryInk)
                    }
                    Spacer()
                    QuranMicroPill(title: "reset", isDisabled: store.readPagesAllTime.isEmpty) {
                        showResetConfirm = true
                    }
                }
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)
        }
    }

    // MARK: - 5. About & Verified Data Sources

    private var aboutCard: some View {
        let t = theme.tokens
        return VStack(alignment: .leading, spacing: 8) {
            sectionTitle("tentang")

            VStack(alignment: .leading, spacing: 10) {
                infoRow(label: "mushaf", value: "Hafs 'an 'Ashim (Uthmani)")
                Divider().overlay(t.hairline)
                infoRow(label: "terjemahan", value: "Bahasa Indonesia (Kemenag RI)")
                Divider().overlay(t.hairline)
                infoRow(label: "tipografi", value: "Amiri Quran & Scheherazade New")
                Divider().overlay(t.hairline)
                infoRow(label: "audio murattal", value: "EveryAyah.com (streaming & cache)")
                Divider().overlay(t.hairline)
                infoRow(label: "privasi", value: "100% offline · tanpa iklan")
            }
            .padding(16)
            .quranEditorialSurface(cornerRadius: 18)

            Text("al-qur'an v1.0.0 · dirancang tenang untuk tilawah harian")
                .font(.system(size: 11))
                .foregroundStyle(t.secondaryInk.opacity(0.75))
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.top, 6)
        }
    }

    private func infoRow(label: String, value: String) -> some View {
        let t = theme.tokens
        return HStack {
            Text(label)
                .font(.system(size: 13))
                .foregroundStyle(t.secondaryInk)
            Spacer()
            Text(value)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(t.primaryInk)
                .multilineTextAlignment(.trailing)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(theme.tokens.secondaryInk)
            .padding(.leading, 4)
    }
}
