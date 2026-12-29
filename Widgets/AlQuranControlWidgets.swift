#if compiler(>=6.0)
import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Native iOS 18 / 26 / 27 Liquid Glass Control Center, Lock Screen & Action Button Controls
// Surface automatically in:
// 1. iOS 26 / 27 Liquid Glass Control Center (1x1 Orb, 2x1 Pillbar, 2x2 Tile)
// 2. iPhone Lock Screen Bottom Corner Quick Controls
// 3. iPhone 15 Pro / 16 / 17 Action Button -> Controls Picker

@available(iOSApplicationExtension 18.0, *)
struct ControlReadingStateValue: Sendable {
    let primaryTitle: String
    let murattalTitle: String
    let spotSubtitle: String
    let hifzTitle: String
    let hifzSubtitle: String
}

@available(iOSApplicationExtension 18.0, *)
struct ControlReadingValueProvider: ControlValueProvider {
    var previewValue: ControlReadingStateValue {
        ControlReadingStateValue(
            primaryTitle: "Last Read",
            murattalTitle: "Murattal",
            spotSubtitle: "Al-Kahf · 18:10",
            hifzTitle: "Hifz Mode",
            hifzSubtitle: "Juz 15 · p. 294"
        )
    }

    func currentValue() async throws -> ControlReadingStateValue {
        let snap = QuranWidgetSharedBridge.readSnapshot() ?? QuranWidgetSyncSnapshot()
        let canonical = QuranWidgetSharedBridge.canonicalSurahNames(for: snap.lastSurahNumber)
        let sName = snap.lastSurahName.isEmpty ? canonical.latin : snap.lastSurahName
        let spot = "\(sName) · \(snap.lastSurahNumber):\(snap.lastAyahNumber)"
        let primary = QuranControlHelpers.pick(snap.languageRaw, en: "Last Read", id: "Lanjut Baca", ms: "Sambung Baca")
        let murattal = QuranControlHelpers.pick(snap.languageRaw, en: "Play Murattal", id: "Putar Tilawah", ms: "Main Tilawah")
        let hifz = QuranControlHelpers.pick(snap.languageRaw, en: "Hifz Mode", id: "Mode Hifz", ms: "Mod Hifz")
        let pageWord = QuranControlHelpers.pick(snap.languageRaw, en: "p.", id: "hal.", ms: "hlm.")
        return ControlReadingStateValue(
            primaryTitle: primary,
            murattalTitle: murattal,
            spotSubtitle: spot,
            hifzTitle: hifz,
            hifzSubtitle: "Juz \(snap.lastJuz) · \(pageWord) \(snap.lastPage)"
        )
    }
}

@available(iOSApplicationExtension 18.0, *)
struct AlQuranContinueReadingControl: ControlWidget {
    static let kind = "com.ivanaffriandi.alquran.control.continueReading"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind, provider: ControlReadingValueProvider()) { state in
            ControlWidgetButton(action: ControlContinueReadingIntent()) {
                Label {
                    Text(state.primaryTitle)
                    Text(state.spotSubtitle)
                } icon: {
                    Image(systemName: "book.pages.fill")
                }
            }
            .tint(Color(red: 0.24, green: 0.54, blue: 0.88))
        }
        .displayName("Continue Last Read")
        .description("Jump straight to your active Surah and verse from Control Center, Lock Screen, or Action Button.")
    }
}

@available(iOSApplicationExtension 18.0, *)
struct AlQuranPlayMurattalControl: ControlWidget {
    static let kind = "com.ivanaffriandi.alquran.control.playMurattal"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind, provider: ControlReadingValueProvider()) { state in
            ControlWidgetButton(action: ControlPlayMurattalIntent()) {
                Label {
                    Text(state.murattalTitle)
                    Text(state.spotSubtitle)
                } icon: {
                    Image(systemName: "waveform")
                }
            }
            .tint(Color(red: 0.16, green: 0.62, blue: 0.56))
        }
        .displayName("Play Murattal Recitation")
        .description("Stream Qur'an recitation instantly from your last read verse.")
    }
}

@available(iOSApplicationExtension 18.0, *)
struct AlQuranHifzControl: ControlWidget {
    static let kind = "com.ivanaffriandi.alquran.control.hifzMode"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind, provider: ControlReadingValueProvider()) { state in
            ControlWidgetButton(action: ControlOpenHifzModeIntent()) {
                Label {
                    Text(state.hifzTitle)
                    Text(state.hifzSubtitle)
                } icon: {
                    Image(systemName: "rectangle.portrait.on.rectangle.portrait.fill")
                }
            }
            .tint(Color(red: 0.44, green: 0.36, blue: 0.86))
        }
        .displayName("Hifz Memorization")
        .description("Open your active Surah with Hifz memorization veil ready for recitation.")
    }
}

// MARK: - Zero-Launch Interactive Tasbih +1 Control

@available(iOSApplicationExtension 18.0, *)
struct ControlTasbihStateValue: Sendable {
    let titleText: String
    let countSubtitle: String
}

@available(iOSApplicationExtension 18.0, *)
struct ControlTasbihValueProvider: ControlValueProvider {
    var previewValue: ControlTasbihStateValue {
        ControlTasbihStateValue(
            titleText: "Tasbih · 27/33",
            countSubtitle: "Subhanallah"
        )
    }

    func currentValue() async throws -> ControlTasbihStateValue {
        let snap = QuranWidgetSharedBridge.readSnapshot() ?? QuranWidgetSyncSnapshot()
        let cycle = [33, 99].contains(snap.tasbihCycle) ? snap.tasbihCycle : 33
        let withinCycle = max(0, snap.tasbihCount) % cycle
        let phrase = QuranControlHelpers.dhikrShortLatin(for: snap.tasbihPhraseIdx)
        return ControlTasbihStateValue(
            titleText: "Tasbih · \(withinCycle)/\(cycle)",
            countSubtitle: phrase
        )
    }
}

@available(iOSApplicationExtension 18.0, *)
struct AlQuranQuickTasbihControl: ControlWidget {
    static let kind = "com.ivanaffriandi.alquran.control.quickTasbih"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind, provider: ControlTasbihValueProvider()) { state in
            ControlWidgetButton(action: ControlIncrementTasbihIntent()) {
                Label {
                    Text(state.titleText)
                    Text(state.countSubtitle)
                } icon: {
                    Image(systemName: "circle.dotted.circle.fill")
                }
            }
            .tint(Color(red: 0.84, green: 0.62, blue: 0.22))
        }
        .displayName("Tasbih Counter (+1)")
        .description("Count dhikr beads directly inside Control Center or with the Action Button without opening the app.")
    }
}

// MARK: - Zero-Launch Interactive Prayer Check-In Toggle Control

@available(iOSApplicationExtension 18.0, *)
struct ControlPrayerToggleValue: Sendable {
    let isCompleted: Bool
    let prayerTitle: String
    let statusSubtitle: String
    let symbolName: String
}

@available(iOSApplicationExtension 18.0, *)
struct ControlPrayerValueProvider: ControlValueProvider {
    var previewValue: ControlPrayerToggleValue {
        ControlPrayerToggleValue(
            isCompleted: true,
            prayerTitle: "Asr · 15:14",
            statusSubtitle: "Logged",
            symbolName: "checkmark.circle.fill"
        )
    }

    func currentValue() async throws -> ControlPrayerToggleValue {
        let now = Date()
        let today = QuranWidgetSharedBridge.todayKey()
        let snap = QuranWidgetSharedBridge.readSnapshot() ?? QuranWidgetSyncSnapshot()
        let lang = AppLanguage(rawValue: snap.languageRaw) ?? .english
        let prayerSnap = QuranPrayerCalculator.snapshot(now: now, presetID: snap.prayerCityPresetID)
        let completedSet: Set<String> = (snap.completedPrayersDate == today) ? Set(snap.completedPrayers) : []

        if let activeKind = QuranControlHelpers.currentEnteredObligatoryPrayer(in: prayerSnap, at: now) {
            let done = completedSet.contains(activeKind.rawValue)
            let timeStr = prayerSnap.todayEntries
                .first(where: { $0.kind == activeKind })
                .map { prayerSnap.formattedTime($0.time) } ?? ""
            let doneWord = QuranControlHelpers.pick(snap.languageRaw, en: "Prayed ✓", id: "Sudah Sholat ✓", ms: "Sudah Solat ✓")
            let tapWord = QuranControlHelpers.pick(snap.languageRaw, en: "Tap to log", id: "Ketuk catat", ms: "Ketik rekod")
            return ControlPrayerToggleValue(
                isCompleted: done,
                prayerTitle: "\(activeKind.title(for: lang)) · \(timeStr)",
                statusSubtitle: done ? doneWord : tapWord,
                symbolName: done ? "checkmark.circle.fill" : activeKind.systemIcon
            )
        } else {
            let nextP = prayerSnap.nextPrayer
            let nextClock = prayerSnap.formattedTime(nextP.time)
            let waitWord = QuranControlHelpers.pick(snap.languageRaw, en: "Upcoming", id: "Berikutnya", ms: "Seterusnya")
            return ControlPrayerToggleValue(
                isCompleted: false,
                prayerTitle: "\(nextP.kind.title(for: lang)) · \(nextClock)",
                statusSubtitle: waitWord,
                symbolName: nextP.kind.systemIcon
            )
        }
    }
}

@available(iOSApplicationExtension 18.0, *)
struct AlQuranLogPrayerControl: ControlWidget {
    static let kind = "com.ivanaffriandi.alquran.control.logPrayer"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind, provider: ControlPrayerValueProvider()) { state in
            ControlWidgetToggle(
                isOn: state.isCompleted,
                action: ControlToggleCurrentPrayerIntent()
            ) {
                Label {
                    Text(state.prayerTitle)
                    Text(state.statusSubtitle)
                } icon: {
                    Image(systemName: state.symbolName)
                }
            }
            .tint(Color(red: 0.18, green: 0.68, blue: 0.48))
        }
        .displayName("Log Current Prayer")
        .description("Check off the active obligatory prayer directly from Control Center once its time has entered.")
    }
}

// MARK: - Live Qibla Bearing & Compass Launch Control

@available(iOSApplicationExtension 18.0, *)
struct ControlQiblaStateValue: Sendable {
    let titleText: String
    let bearingSubtitle: String
}

@available(iOSApplicationExtension 18.0, *)
struct ControlQiblaValueProvider: ControlValueProvider {
    var previewValue: ControlQiblaStateValue {
        ControlQiblaStateValue(
            titleText: "Qibla · 295° NW",
            bearingSubtitle: "Jakarta"
        )
    }

    func currentValue() async throws -> ControlQiblaStateValue {
        let snap = QuranWidgetSharedBridge.readSnapshot() ?? QuranWidgetSyncSnapshot()
        let prayerSnap = QuranPrayerCalculator.snapshot(now: Date(), presetID: snap.prayerCityPresetID)
        let lat = snap.gpsHasFix ? snap.gpsLatitude : prayerSnap.preset.latitude
        let lon = snap.gpsHasFix ? snap.gpsLongitude : prayerSnap.preset.longitude
        let city = (snap.gpsHasFix && !snap.gpsCityName.isEmpty) ? snap.gpsCityName : prayerSnap.preset.cityName
        let deg = QuranControlHelpers.qiblaBearingDegrees(latitude: lat, longitude: lon)
        let card = QuranControlHelpers.cardinalDirection(for: deg)
        let qiblaWord = QuranControlHelpers.pick(snap.languageRaw, en: "Qibla", id: "Kiblat", ms: "Kiblat")
        return ControlQiblaStateValue(
            titleText: "\(qiblaWord) · \(deg)° \(card)",
            bearingSubtitle: city
        )
    }
}

@available(iOSApplicationExtension 18.0, *)
struct AlQuranQiblaControl: ControlWidget {
    static let kind = "com.ivanaffriandi.alquran.control.qiblaCompass"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind, provider: ControlQiblaValueProvider()) { state in
            ControlWidgetButton(action: ControlOpenQiblaCompassIntent()) {
                Label {
                    Text(state.titleText)
                    Text(state.bearingSubtitle)
                } icon: {
                    Image(systemName: "location.north.line.fill")
                }
            }
            .tint(Color(red: 0.78, green: 0.58, blue: 0.24))
        }
        .displayName("Qibla Compass")
        .description("See your city's Makkah Qibla bearing at a glance and open the live Horological Qibla Compass.")
    }
}
#endif
