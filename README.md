# Al-Qur'an for iOS

Native Al-Qur'an app for iPhone and iPad built with SwiftUI. Works offline with the complete Uthmani script, translations in seven languages, verse-by-verse audio recitations, tafsir, prayer schedule, and a personal study journal.

## Downloads

Prebuilt `.ipa` packages are available on the [Releases](https://github.com/ivanaffriandi/AlQuraniOS/releases/latest) page:

- `AlQuran.ipa` — full build including Home Screen & Lock Screen widgets (iOS 18+, native Liquid Glass on iOS 26+)
- `AlQuran-NoWidgets.ipa` — single bundle ID build for sideloading with a free Apple ID via Sideloadly or AltStore (iOS 18+)
- `AlQuran-iOS8.ipa` — dedicated legacy UIKit build (`armv7` / `armv7s` / `arm64`) for iOS 8.0 and newer
- `AlQuran-iOS6.ipa` — dedicated classic 32-bit UIKit build (`armv7` / `armv7s`) for iOS 6.0 and newer

## Features

- **Reading:** All 114 surahs (6,236 verses) across verse-by-verse list, 604-page Madani Mushaf layout, and continuous translation flow. Includes Amiri Qur'an and Scheherazade New typography, 15-rule color tajwid, word-by-word glosses, and word-masking hifz practice.
- **Tafsir & Context:** Kemenag RI, Ibn Kathir, Al-Jalalayn, and Ma'ariful Qur'an with local disk caching, surah overview notes, and classical Asbabun Nuzul narrations.
- **Audio:** Gapless recitation streaming and per-surah offline MP3 downloads for 6 reciters (Al-Afasy, Al-Husary, Al-Minshawi, As-Sudais, Abdul Basit, Al-Ghamdi), repeat modes, sleep timer, and synchronized word tracking.
- **Prayer & Calendar:** Offline astronomical prayer time calculation, magnetic Qibla compass, daily adhkar and tasbih counter, fasting log, and dual Gregorian-Hijri calendar.
- **Journal:** Personal notes with embedded verse quotes, automatic `surah:ayah` link detection, tags, checklists, voice recordings, optional 6-digit PIN vault, and `.qbackup` export/restore.

## Included Translations

| Language | Edition |
| :--- | :--- |
| English | Saheeh International |
| Bahasa Indonesia | Kementerian Agama RI |
| Nederlands | Sofian S. Siregar |
| Français | Muhammad Hamidullah |
| Deutsch | Bubenheim & Elyas |
| 中文 | Ma Jian |
| 日本語 | Ryoichi Mita |

## Project Structure

```text
Sources/      SwiftUI app source (views, services, models, design system)
Widgets/      WidgetKit & Live Activity targets
Legacy/       Standalone Objective-C / UIKit targets for iOS 8 and iOS 6
Resources/    Bundled Qur'an JSON corpus, Arabic fonts, and notification tones
project.yml   XcodeGen project specification
scripts/      Build and packaging scripts
```

## Building from Source

Requires macOS with Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
xcodegen generate
open AlQuran.xcodeproj
```

## Data Sources

- Qur'an Uthmani Hafs text: Tanzil Project
- Translations & Tafsir: Kementerian Agama RI, Quran.com API, `spa5k/tafsir_api`
- Audio recitations: EveryAyah.com

Copyright (c) 2026 Ivan Affriandi
