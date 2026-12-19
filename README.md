# Al-Qur'an — Native iOS 26 / 27 Liquid Glass

A calm, minimalist native **SwiftUI** Al-Qur'an app crafted for **iOS 26 / 27 Liquid Glass**, with elastic 120Hz physics, authentic photographic atmospheric themes, dual-language **English** (default) & **Bahasa Indonesia** support, and a native side-by-side inline audio pillbar when the floating tab bar minimizes on scroll.

## Highlights

- **iOS 26 / 27 Liquid Glass & Kenyal Physics**: Native `.glassEffect(.regular, in: ...)` orbs, pills, and floating concentric drawers with translucent glass refraction, specular rim highlights, and volume-preserving elastic press springs.
- **Side-by-Side Inline Audio Pillbar**: Built with `.tabViewBottomAccessory(isEnabled:)` + `.tabBarMinimizeBehavior(.onScrollDown)` + `tabViewBottomAccessoryPlacement` (`.expanded` / `.inline`) so the recitation pill sits beside the minimized floating tab bar.
- **Minimalist Start Page**: First-launch welcome experience with live atmosphere switcher, `EN` / `ID` toggle, and soft breathing glow.
- **12 Distinct Themes**: `Auto`, `Gallery Paper`, `Warm Parchment`, `Midnight OLED`, and 8 photographic atmospheric themes (`Sky Mist`, `Rosewater Dawn`, `Golden Hour`, `Sage Courtyard`, `Pine Dusk`, `Pacific Abyss`, `Aurora Indigo`, `Velvet Plum`).
- **Bilingual (English Default & Bahasa Indonesia)**: Complete **114 Surahs, 6,236 verses, 604 Madani pages, 30 Juz** with Uthmani Hafs script, Sahih International (English), Kemenag RI (Indonesian), Latin transliteration, and bundled **Amiri Quran** & **Scheherazade New** fonts.
- **True Right-Aligned Arabic**: Unified `QuranArabicText` ensures physically right-aligned RTL verse layout across Verse List, Mushaf Pages, Search, Bookmarks, and sheets.

## Cloud `.ipa` Build

Push to `main` to build via GitHub Actions (`.github/workflows/ios-cloud-build.yml` on `macos-26`):
- `AlQuran-iPhone-IPA` (`AlQuran.ipa`) for Sideloadly / Impactor / AltStore.
- `AlQuran-Simulator-Zip` (`AlQuran-Simulator.app.zip`) for iOS Simulator.

---
Created by **Ivan Affriandi** · © 2026 Ivan Affriandi
