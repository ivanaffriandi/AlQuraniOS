import SwiftUI

// MARK: - Dedicated Full-Screen Native Prayer Times Page (Pushed From Read, Zero Drawer Cramping!)

struct PrayerTimesPageView: View {
    @EnvironmentObject private var store: QuranStore
    @EnvironmentObject private var qiblaService: QuranQiblaService
    @Environment(\.quranTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @State private var currentTimeZone: TimeZone = .current

    var body: some View {
        let t = theme.tokens
        let lang = store.language
        let isEN = (lang == .english)

        ZStack(alignment: .top) {
            QuranLiquidCanvas()

            TimelineView(.periodic(from: .now, by: 1.0)) { context in
                let now = context.date
                let snap = QuranPrayerCalculator.snapshot(
                    now: now,
                    presetID: store.prayerCityPresetID,
                    deviceTimeZone: currentTimeZone
                )
                let entered = snap.activeJustEnteredPrayer
                let emerald = Color(red: 0.16, green: 0.72, blue: 0.48)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        // 1. Live Solar Countdown Hero Card
                        VStack(alignment: .leading, spacing: 16) {
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(entered != nil ? emerald : t.accent)
                                            .frame(width: 7, height: 7)
                                        Text(
                                            entered != nil
                                                ? (isEN ? "Prayer Time Entered" : "Waktu Sholat Masuk")
                                                : L.nextPrayerLabel(lang)
                                        )
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(entered != nil ? emerald : t.secondaryInk)
                                    }

                                    Text((entered ?? snap.nextPrayer).kind.title(for: lang))
                                        .font(.system(size: 30, weight: .bold))
                                        .tracking(-0.7)
                                        .foregroundStyle(t.primaryInk)

                                    Text("\(snap.preset.cityName) · \(snap.timeZoneBadge) · \(store.hijriDateString(date: now))")
                                        .font(.system(size: 12))
                                        .foregroundStyle(t.secondaryInk)
                                        .lineLimit(1)
                                }

                                Spacer()

                                VStack(alignment: .trailing, spacing: 4) {
                                    Text(snap.formattedTime((entered ?? snap.nextPrayer).time))
                                        .font(.system(size: 28, weight: .bold).monospacedDigit())
                                        .tracking(-0.6)
                                        .foregroundStyle(entered != nil ? emerald : t.accent)

                                    HStack(spacing: 4) {
                                        Text("−\(snap.formattedCountdown)")
                                            .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                                            .contentTransition(.numericText(countsDown: true))
                                            .foregroundStyle(t.primaryInk)
                                        Text(L.prayerLeft(lang))
                                            .font(.system(size: 12))
                                            .foregroundStyle(t.secondaryInk)
                                    }
                                }
                            }

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(t.insetSurface)
                                    Capsule()
                                        .fill(
                                            LinearGradient(
                                                colors: [t.accent, t.softGold],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .frame(width: max(10, geo.size.width * snap.progress))
                                        .animation(.easeInOut(duration: 0.45), value: snap.progress)
                                }
                            }
                            .frame(height: 5.5)
                        }
                        .padding(20)
                        .quranEditorialSurface(cornerRadius: 22)

                        // 2. Quick Companion Cards: Qibla Compass & Fasting
                        HStack(spacing: 10) {
                            Button {
                                QuranHaptics.selection()
                                store.showQiblaSheet = true
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "location.north.line")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(t.accent)
                                        .frame(width: 34, height: 34)
                                        .background(t.accent.opacity(0.12), in: Circle())

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(L.qiblaTitle(lang))
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(t.primaryInk)
                                        Text("\(Int(snap.qiblaBearingDegrees.rounded()))° \(snap.qiblaCardinalLabel)")
                                            .font(.system(size: 11.5).monospacedDigit())
                                            .foregroundStyle(t.secondaryInk)
                                    }
                                    Spacer(minLength: 0)
                                }
                                .padding(13)
                                .frame(maxWidth: .infinity)
                                .quranEditorialSurface(cornerRadius: 18)
                            }
                            .quranElasticCardPress()

                            Button {
                                QuranHaptics.selection()
                                store.showFastingSheet = true
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "moon.stars")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(t.softGold)
                                        .frame(width: 34, height: 34)
                                        .background(t.softGold.opacity(0.14), in: Circle())

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(store.isHijriRamadan(date: now) ? L.ramadanTitle(lang) : (isEN ? "Fasting" : "Puasa"))
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(t.primaryInk)
                                        Text("Imsak \(snap.formattedTime(snap.imsakTime))")
                                            .font(.system(size: 11.5).monospacedDigit())
                                            .foregroundStyle(t.secondaryInk)
                                    }
                                    Spacer(minLength: 0)
                                }
                                .padding(13)
                                .frame(maxWidth: .infinity)
                                .quranEditorialSurface(cornerRadius: 18)
                            }
                            .quranElasticCardPress()
                        }

                        // 3. Today's Full 6-Time Schedule
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L.prayerTodayLabel(lang))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 4)

                            VStack(spacing: 0) {
                                ForEach(Array(snap.todayEntries.enumerated()), id: \.element.id) { idx, entry in
                                    let isNext = (entry.kind == snap.nextPrayer.kind && abs(entry.time.timeIntervalSince(snap.nextPrayer.time)) < 120)
                                    let hasPassed = entry.time <= now

                                    HStack(spacing: 13) {
                                        Image(systemName: entry.kind.systemIcon)
                                            .font(.system(size: 14.5, weight: .medium))
                                            .foregroundStyle(isNext ? t.accent : (hasPassed ? t.secondaryInk.opacity(0.58) : t.primaryInk))
                                            .frame(width: 32, height: 32)
                                            .background(isNext ? t.accent.opacity(0.14) : t.insetSurface, in: Circle())

                                        Text(entry.kind.title(for: lang))
                                            .font(.system(size: 15, weight: isNext ? .semibold : .medium))
                                            .foregroundStyle(hasPassed && !isNext ? t.secondaryInk : t.primaryInk)

                                        Spacer()

                                        if isNext {
                                            Text(L.prayerUpNext(lang))
                                                .font(.system(size: 10.5, weight: .semibold))
                                                .foregroundStyle(t.accent)
                                                .padding(.horizontal, 9)
                                                .padding(.vertical, 3.5)
                                                .background(t.accent.opacity(0.12), in: Capsule())
                                        }

                                        Text(snap.formattedTime(entry.time))
                                            .font(.system(size: 15, weight: isNext ? .bold : .medium).monospacedDigit())
                                            .foregroundStyle(isNext ? t.accent : (hasPassed ? t.secondaryInk.opacity(0.75) : t.primaryInk))
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 13.5)
                                    .background(isNext ? t.accent.opacity(0.06) : Color.clear)

                                    if idx < snap.todayEntries.count - 1 {
                                        Divider().overlay(t.hairline).padding(.leading, 60)
                                    }
                                }
                            }
                            .quranEditorialSurface(cornerRadius: 20)
                        }

                        // 4. Astronomical Sunnah Windows
                        VStack(alignment: .leading, spacing: 8) {
                            Text(isEN ? "Sunnah Windows" : "Waktu Sunnah Harian")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 4)

                            HStack(spacing: 9) {
                                sunnahTile(
                                    title: isEN ? "Tahajjud" : "Sepertiga Malam",
                                    time: snap.formattedTime(snap.lastThirdNightTime),
                                    tokens: t
                                )
                                sunnahTile(
                                    title: "Imsak",
                                    time: snap.formattedTime(snap.imsakTime),
                                    tokens: t
                                )
                                sunnahTile(
                                    title: "Dhuha",
                                    time: snap.formattedTime(snap.dhuhaTime),
                                    tokens: t
                                )
                            }
                        }

                        // 5. Location, Calculation Method & Soft Chime Alerts
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L.secPrayerReminder(lang))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 4)

                            VStack(spacing: 13) {
                                QuranSettingsMenuRow(
                                    title: L.prayerCityLabel(lang),
                                    subtitle: L.prayerMethodNote(lang, snap.preset.method.name),
                                    valueText: store.prayerCityPresetID == PrayerCityPreset.autoID
                                        ? "Auto (\(snap.preset.cityName))"
                                        : (store.prayerCityPresetID == PrayerCityPreset.gpsID ? "GPS · \(snap.preset.cityName)" : snap.preset.cityName)
                                ) {
                                    Button {
                                        QuranHaptics.selection()
                                        qiblaService.requestGPSForPrayerTimes { city in
                                            store.prayerCityPresetID = PrayerCityPreset.gpsID
                                            store.showToast(isEN ? "Location set to \(city)" : "Lokasi disetel ke \(city)")
                                        }
                                    } label: {
                                        Label(isEN ? "Use Current GPS" : "Gunakan GPS Saat Ini", systemImage: "location")
                                    }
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

                                    QuranSettingsMenuRow(
                                        title: L.alertToneLabel(lang),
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
                            .quranEditorialSurface(cornerRadius: 20)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 60)
                    .padding(.bottom, 28)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .containerRelativeFrame(.horizontal)
                }
                .quranStatusBarScrollBlur()
            }

            // Floating Top Liquid Glass Header
            topHeaderBar(tokens: t, lang: lang, isEN: isEN)
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .zIndex(14)
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
            currentTimeZone = .current
        }
    }

    private func topHeaderBar(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        HStack(spacing: 10) {
            QuranHeaderOrb(glyph: .backArrow, size: 40, iconSize: 15.5, accessibilityTitle: "Back") {
                QuranHaptics.light()
                dismiss()
            }

            Text(L.prayerTimesTitle(lang))
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(t.primaryInk)
                .padding(.horizontal, 16)
                .frame(height: 40)
                .quranGlassCapsule()

            Spacer()

            Button {
                QuranHaptics.selection()
                qiblaService.requestGPSForPrayerTimes { city in
                    store.prayerCityPresetID = PrayerCityPreset.gpsID
                    store.showToast(isEN ? "Location set to \(city)" : "Lokasi disetel ke \(city)")
                }
            } label: {
                Group {
                    if qiblaService.isLocatingGPS {
                        ProgressView().controlSize(.mini).tint(t.accent)
                    } else {
                        Image(systemName: store.prayerCityPresetID == PrayerCityPreset.gpsID ? "location.fill" : "location")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(store.prayerCityPresetID == PrayerCityPreset.gpsID ? t.accent : t.primaryInk)
                    }
                }
                .frame(width: 40, height: 40)
                .contentShape(Circle())
                .quranGlassOrb(interactive: true)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("GPS")
        }
    }

    private func sunnahTile(title: String, time: String, tokens t: QuranThemeTokens) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(t.secondaryInk)
                .lineLimit(1)
            Text(time)
                .font(.system(size: 15.5, weight: .bold).monospacedDigit())
                .foregroundStyle(t.primaryInk)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .quranEditorialSurface(cornerRadius: 16)
    }
}

