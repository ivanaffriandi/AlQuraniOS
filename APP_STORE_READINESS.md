# App Store Release Readiness Checklist

Everything technical in the repository is already configured for App Store Review:
- **Privacy Manifest (`ITMS-91053`):** `Resources/PrivacyInfo.xcprivacy` bundled in both `AlQuran` and `AlQuranWidgets`.
- **Export Compliance:** `ITSAppUsesNonExemptEncryption = false` set on both targets (skips the encryption questionnaire on TestFlight / App Store Connect).
- **Declared Localizations:** `id` (Bahasa Indonesia), `ms` (Bahasa Melayu), `en` (English) registered in `CFBundleLocalizations`.
- **Permission Purpose Strings:** Location, Microphone, Speech Recognition, and Photo Library descriptions synced in `project.yml` and `Resources/Info.plist`.
- **Review-Safe Settings:** The internal *Developer / Trial* preview menu is hidden automatically in Release builds (`#if DEBUG` only; tap the Version row 7 times in *Settings → About* if you ever want to toggle it on your own device).
- **In-App Attributions & Privacy Notice:** Included under *Settings → About* (Uthmani script, Kemenag RI, Tafsir Pimpinan Ar-Rahman, Saheeh International, SIL OFL 1.1 Arabic fonts, and on-device privacy summary).

---

## Steps Once Your Apple Developer Account ($99/year) Is Active

1. **Register Identifiers in Apple Developer Portal (`developer.apple.com`):**
   - **App Group:** `group.com.ivanaffriandi.alquran`
   - **iCloud Container:** `iCloud.com.ivanaffriandi.alquran`
   - **App ID 1:** `com.ivanaffriandi.alquran` (enable *App Groups*, *iCloud* with CloudKit/iCloud Documents)
   - **App ID 2:** `com.ivanaffriandi.alquran.widgets` (enable *App Groups*)

2. **Publish Static Privacy & Support URLs:**
   - Host `docs/PRIVACY_POLICY.md` and `docs/SUPPORT.md` on your personal website (e.g. `ivanaffriandi.com/alquran/privacy` and `ivanaffriandi.com/alquran/support`) or enable GitHub Pages on `/docs`.

3. **Build & Upload Archive to TestFlight / App Store Connect:**
   - Find your 10-character Team ID in Apple Developer Account → *Membership Details*.
   - Run:
     ```bash
     TEAM_ID="YOUR10CHARID" bash scripts/build-appstore-archive.sh
     ```
   - Upload `build/AppStore/AlQuran.xcarchive` via **Xcode Organizer** or `build/AppStore/Export/AlQuran.ipa` via **Apple Transporter**.

4. **App Store Connect Metadata:**
   - **Category:** Reference (Primary), Lifestyle (Secondary)
   - **Age Rating:** `4+`
   - **App Privacy ("Nutrition Labels"):** Select *Data Not Collected* (all reading logs, location calculations, and notes remain on-device or in the user's personal iCloud account).
   - **Screenshots Required:** 6.9" iPhone (1320×2868) and 13" iPad Pro (2064×2752).
