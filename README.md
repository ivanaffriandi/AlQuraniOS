# al-qur'an — native iOS 26 / 27 Liquid Glass

Aplikasi native **SwiftUI + iOS 26 / 27 Liquid Glass** untuk membaca Al-Qur'an dengan desain bersih, minimalis, tenang di mata, dan performa 120Hz ProMotion — mengadaptasi langsung bahasa desain, fisika pegas kenyal, floating concentric drawers, dan sistem tema dari project **`noonios`**.

## Highlight Desain & Fitur

- **Liquid Glass iOS 26 / 27 & Fisika Kenyal (`noonios` DNA)**:
  - Native `.glassEffect(.regular, in: ...)` untuk tombol orb, kapsul header, mini-player, toast, dan floating tab bar (`.tabBarMinimizeBehavior(.onScrollDown)`), tanpa `.interactive()` gesture conflict & tanpa blanking cell saat scroll cepat.
  - Spring physics 120Hz (`QuranLiquidSpring`) dengan *jelly press*, *elastic card squish*, dan *matchedGeometryEffect* morphing pill tracks.
  - Single-layer floating concentric drawer (`quranDrawer` + `QuranAutosizingSheet`) yang mengikuti radius bezel fisik iPhone.
  - Progressive untinted optical blur di belakang status bar / Dynamic Island (`quranStatusBarScrollBlur`).
- **100% Offline-First (114 Surah · 6.236 Ayat · 604 Halaman · 30 Juz)**:
  - Seluruh teks Uthmani Hafs (`api.alquran.cloud`), terjemahan Bahasa Indonesia Kemenag RI, transliterasi Latin, penanda sajdah, hizb, juz, dan halaman Madani (1–604) dibundel di `Resources/Data/quran.json` (3.5 MB).
  - Font kaligrafi Arab open-source dibundel: **Amiri Quran** & **Scheherazade New** (+ opsi **Naskh Sistem**).
- **Dual Mode Baca + Zen Mode**:
  - **Mode Ayat**: baca vertikal nyaman dengan spasi lega, opsional transliterasi & terjemahan, ketuk 2× untuk bookmark cepat, ketuk 1× untuk membuka *Aksi Ayat*.
  - **Mode Mushaf**: geser kanan-ke-kiri (**RTL**) per halaman 1–604 seperti membaca mushaf cetak.
  - **Zen Mode**: ketuk kanvas untuk menyembunyikan seluruh chrome saat membaca.
- **Pencarian Instan Offline**: cari teks Arab (tanpa harakat), transliterasi Latin, terjemahan Indonesia, nama/nomor surah, hingga lompat langsung `2:255`.
- **Murattal Streaming + Offline Cache**: 6 qari (`Al-Afasy`, `Al-Husari`, `Al-Minshawi`, `As-Sudais`, `Abdul Basit`, `Al-Ghamdi`), highlight ayat otomatis + auto-scroll, *Lock Screen / AirPods* controls (`MPNowPlayingInfoCenter`), mode ulang (`mati` / `ulang ayat` / `ulang surah`), kecepatan `0.75x–1.5x`, sleep timer, dan unduh per surah untuk offline.
- **Penanda, Catatan Tadabbur & Kartu Bagikan**: bookmark, catatan pribadi per ayat, *Terakhir Dibaca*, riwayat bacaan, target halaman harian & streak khatam, plus generator gambar **Kartu Ayat** rapi sesuai tema aktif.
- **18 Tema Bacaan Tenang**: termasuk *otomatis*, *alabaster*, *kertas mushaf*, *celadon*, *obsidian*, *grafit*, *hutan pinus*, dan 7 atmosfer lembut (*embun pagi*, *senja hutan*, *lembayung*, *aurora*, dll.).

## Cloud `.ipa` Build (Tanpa Xcode Lokal)

Push repo ini ke GitHub (branch `main`). Workflow `.github/workflows/ios-cloud-build.yml` berjalan di **`macos-26`** (Xcode 26 / 27) + **XcodeGen**, dan menghasilkan:

1. **`AlQuran-iPhone-IPA` (`AlQuran.ipa`)** — unsigned `.ipa`, langsung install ke iPhone via **Sideloadly**, **Impactor**, atau **AltStore**.
2. **`AlQuran-Simulator-Zip` (`AlQuran-Simulator.app.zip`)** — untuk iOS Simulator.

```bash
git remote add origin https://github.com/<username>/alquran-ios.git
git push -u origin main
```

## Regenerasi Data & Ikon

- Regenerasi `quran.json`: `python3 scripts/build-quran-data.py`
- Regenerasi AppIcon (Light, Dark, Tinted 1024×1024): `swift scripts/render-app-icon.swift Resources/Assets.xcassets/AppIcon.appiconset`
