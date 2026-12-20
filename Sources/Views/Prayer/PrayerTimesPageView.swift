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
                let worship = store.worshipEntry(for: now)
                let isFastedToday = store.isDateFasted(now)
                let dayCtx = store.islamicDayContext(for: now)
                let inRamadan = store.isHijriRamadan(date: now)
                let forbiddenFast = (dayCtx?.isFastingForbidden == true)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        // 1. Live Solar Countdown Hero Card (Clean, Zero Dots, Zero Bottom Loading Bar!)
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(
                                        entered != nil
                                            ? (isEN ? "Prayer Time Entered" : "Waktu Sholat Masuk")
                                            : L.nextPrayerLabel(lang)
                                    )
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(entered != nil ? emerald : t.secondaryInk)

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

                        // 3. Today's Full 6-Time Schedule (with Inline Daily Prayer Check-In Log!)
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(L.prayerTodayLabel(lang))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(t.secondaryInk)
                                    .padding(.leading, 4)

                                Spacer()

                                Text("\(worship.obligatoryCompletedCount)/5")
                                    .font(.system(size: 11, weight: .bold).monospacedDigit())
                                    .foregroundStyle(worship.obligatoryCompletedCount == 5 ? t.primaryButtonLabel : t.accent)
                                    .padding(.horizontal, 8)
                                    .frame(height: 20)
                                    .background(
                                        worship.obligatoryCompletedCount == 5 ? t.accent : t.accent.opacity(0.12),
                                        in: Capsule()
                                    )
                            }

                            VStack(spacing: 0) {
                                ForEach(Array(snap.todayEntries.enumerated()), id: \.element.id) { idx, entry in
                                    let isNext = (entry.kind == snap.nextPrayer.kind && abs(entry.time.timeIntervalSince(snap.nextPrayer.time)) < 120)
                                    let hasPassed = entry.time <= now
                                    let isLogged = worship.completedPrayers.contains(entry.kind.rawValue)

                                    HStack(spacing: 12) {
                                        Image(systemName: entry.kind.systemIcon)
                                            .font(.system(size: 14.5, weight: .medium))
                                            .foregroundStyle(isNext ? t.accent : (hasPassed ? t.secondaryInk.opacity(0.58) : t.primaryInk))
                                            .frame(width: 32, height: 32)
                                            .background(isNext ? t.accent.opacity(0.14) : t.insetSurface, in: Circle())

                                        Text(entry.kind.title(for: lang))
                                            .font(.system(size: 15, weight: isNext ? .semibold : .medium))
                                            .foregroundStyle(hasPassed && !isNext && !isLogged ? t.secondaryInk : t.primaryInk)

                                        Spacer()

                                        if isNext {
                                            Text(L.prayerUpNext(lang))
                                                .font(.system(size: 10.5, weight: .semibold))
                                                .foregroundStyle(t.accent)
                                                .padding(.horizontal, 8.5)
                                                .padding(.vertical, 3)
                                                .background(t.accent.opacity(0.12), in: Capsule())
                                        }

                                        Text(snap.formattedTime(entry.time))
                                            .font(.system(size: 15, weight: isNext ? .bold : .medium).monospacedDigit())
                                            .foregroundStyle(isNext ? t.accent : (hasPassed ? t.secondaryInk.opacity(0.75) : t.primaryInk))

                                        if entry.kind.isObligatory {
                                            Button {
                                                withAnimation(QuranLiquidSpring.morph) {
                                                    store.toggleWorshipPrayer(entry.kind.rawValue, for: now)
                                                }
                                            } label: {
                                                Image(systemName: isLogged ? "checkmark.circle.fill" : "circle")
                                                    .font(.system(size: 20, weight: .medium))
                                                    .foregroundStyle(isLogged ? t.accent : t.strongHairline)
                                                    .contentTransition(.symbolEffect(.replace))
                                                    .frame(width: 28, height: 28)
                                                    .contentShape(Circle())
                                            }
                                            .buttonStyle(.plain)
                                            .accessibilityLabel(entry.kind.title(for: lang))
                                        } else {
                                            Color.clear.frame(width: 28, height: 28)
                                        }
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 12.5)
                                    .background(isNext ? t.accent.opacity(0.06) : Color.clear)

                                    if idx < snap.todayEntries.count - 1 {
                                        Divider().overlay(t.hairline).padding(.leading, 60)
                                    }
                                }
                            }
                            .quranEditorialSurface(cornerRadius: 20)
                        }

                        // 3B. Integrated Today's Fasting Log & Suhoor/Iftar Progress Card
                        VStack(alignment: .leading, spacing: 11) {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 2.5) {
                                    Text(
                                        inRamadan
                                            ? (isEN ? "Ramadan Day \(store.hijriDayNumber(date: now))" : "Ramadhan Hari ke-\(store.hijriDayNumber(date: now))")
                                            : (dayCtx?.label ?? (isEN ? "Sunnah / Qadha Fast" : "Puasa Sunnah / Qadha"))
                                    )
                                    .font(.system(size: 14.5, weight: .semibold))
                                    .foregroundStyle(forbiddenFast ? Color.orange : t.primaryInk)
                                    .lineLimit(1)

                                    Text("Imsak \(snap.formattedTime(snap.imsakTime)) · Fajr \(snap.formattedTime(snap.fajrTime)) · Maghrib \(snap.formattedTime(snap.maghribTime))")
                                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                                        .foregroundStyle(t.secondaryInk)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.85)
                                }

                                Spacer(minLength: 6)

                                if !forbiddenFast {
                                    Button {
                                        withAnimation(QuranLiquidSpring.morph) {
                                            store.toggleFastLogged(for: now)
                                        }
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: isFastedToday ? "checkmark.circle.fill" : "plus.circle")
                                                .font(.system(size: 12, weight: .semibold))
                                            Text(
                                                isFastedToday
                                                    ? (isEN ? "Fasting" : "Puasa")
                                                    : (isEN ? "Log Fast" : "Catat Puasa")
                                            )
                                            .font(.system(size: 12, weight: .semibold))
                                        }
                                        .foregroundStyle(isFastedToday ? Color.white : t.accent)
                                        .padding(.horizontal, 12)
                                        .frame(height: 32)
                                        .background(isFastedToday ? emerald : t.accent.opacity(0.12), in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            Divider().overlay(t.hairline)

                            Button {
                                QuranHaptics.selection()
                                store.showFastingSheet = true
                            } label: {
                                HStack {
                                    Text(
                                        inRamadan
                                            ? (isEN ? "30-Day Ramadan & Juz Log" : "Catatan Puasa 30 Hari & Juz")
                                            : (isEN ? "Qadha & Sunnah Fasting Log" : "Catatan Qadha & Puasa Sunnah")
                                    )
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(t.secondaryInk)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .foregroundStyle(t.accent)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(16)
                        .quranEditorialSurface(cornerRadius: 20)

                        // 4. Astronomical Sunnah Windows (Tap Tahajjud / Dhuha / Tarawih to log!)
                        VStack(alignment: .leading, spacing: 8) {
                            Text(isEN ? "Sunnah Windows" : "Waktu Sunnah Harian")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(t.secondaryInk)
                                .padding(.leading, 4)

                            HStack(spacing: 9) {
                                tappableSunnahTile(
                                    title: isEN ? "Tahajjud" : "Tahajjud",
                                    time: snap.formattedTime(snap.lastThirdNightTime),
                                    isLogged: worship.completedPrayers.contains("tahajjud"),
                                    tokens: t
                                ) {
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.toggleWorshipPrayer("tahajjud", for: now)
                                    }
                                }
                                sunnahTile(
                                    title: "Imsak",
                                    time: snap.formattedTime(snap.imsakTime),
                                    tokens: t
                                )
                                tappableSunnahTile(
                                    title: "Dhuha",
                                    time: snap.formattedTime(snap.dhuhaTime),
                                    isLogged: worship.completedPrayers.contains("dhuha"),
                                    tokens: t
                                ) {
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.toggleWorshipPrayer("dhuha", for: now)
                                    }
                                }
                            }

                            if inRamadan {
                                let tarawihDone = worship.completedPrayers.contains("tarawih")
                                Button {
                                    withAnimation(QuranLiquidSpring.morph) {
                                        store.toggleWorshipPrayer("tarawih", for: now)
                                    }
                                } label: {
                                    HStack {
                                        Image(systemName: tarawihDone ? "checkmark.circle.fill" : "moon.stars")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(tarawihDone ? t.softGold : t.secondaryInk)
                                        Text(isEN ? "Tarawih Prayer" : "Sholat Tarawih")
                                            .font(.system(size: 13.5, weight: .semibold))
                                            .foregroundStyle(t.primaryInk)
                                        Spacer()
                                        Text(tarawihDone ? (isEN ? "Logged" : "Tercatat") : (isEN ? "Mark Done" : "Tandai"))
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(tarawihDone ? t.softGold : t.accent)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 12)
                                    .quranEditorialSurface(cornerRadius: 16)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 60)
                    .padding(.bottom, max(48, QuranDeviceMetrics.rawBottomInset + 28))
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .ignoresSafeArea(.container, edges: .bottom)
                .quranStatusBarScrollBlur()
            }

            // Floating Top Liquid Glass Header
            topHeaderBar(tokens: t, lang: lang, isEN: isEN)
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .zIndex(14)
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
            currentTimeZone = .current
        }
    }

    @ViewBuilder
    private func prayerGlassHeaderContainer<Content: View>(@ViewBuilder content: () -> Content) -> some View {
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

    private func topHeaderBar(tokens t: QuranThemeTokens, lang: AppLanguage, isEN: Bool) -> some View {
        prayerGlassHeaderContainer {
            HStack(spacing: 8) {
                QuranHeaderOrb(glyph: .backArrow, size: 40, iconSize: 15, accessibilityTitle: "Back") {
                    QuranHaptics.light()
                    dismiss()
                }

                Text(L.prayerTimesTitle(lang))
                    .font(.system(size: 15.5, weight: .semibold))
                    .tracking(-0.15)
                    .foregroundStyle(t.primaryInk)
                    .lineLimit(1)
                    .padding(.horizontal, 16)
                    .frame(height: 40)
                    .quranGlassCapsule(interactive: false)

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

    private func tappableSunnahTile(
        title: String,
        time: String,
        isLogged: Bool,
        tokens t: QuranThemeTokens,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(isLogged ? t.accent : t.secondaryInk)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Image(systemName: isLogged ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(isLogged ? t.accent : t.strongHairline)
                }
                Text(time)
                    .font(.system(size: 15.5, weight: .bold).monospacedDigit())
                    .foregroundStyle(t.primaryInk)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .quranEditorialSurface(cornerRadius: 16)
        }
        .buttonStyle(.plain)
    }
}

