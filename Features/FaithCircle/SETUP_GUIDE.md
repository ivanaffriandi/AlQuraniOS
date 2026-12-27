# Private Faith Circle (Halaqah) & Interactive Widget — 3-Minute Setup Guide

Everything compiles and runs **out of the box offline** in Simulator or on device via `MockCircleService` whenever `SUPABASE_URL` is empty. Follow the 4 quick steps below when you are ready to connect a live Supabase project or customize Xcode targets.

---

## 1. Run `supabase_schema.sql` in Supabase (1 min)

1. Open your Supabase Dashboard → **Authentication → Providers → Anonymous Sign-Ins** and toggle **Enable Anonymous Sign-Ins** **ON** (zero email/password friction).
2. Open **SQL Editor → New Query**, paste the entire contents of `Features/FaithCircle/Backend/supabase_schema.sql`, and click **Run**.
   - Creates all 10 tables (`profiles`, `circles`, `circle_members`, `daily_shared_progress`, `shared_khatam_plans`, `shared_khatam_assignments`, `shared_ayahs`, `prayer_requests`, `prayer_aamiins`, `nudges`), Row Level Security policies, Realtime publication, and atomic RPC functions (`create_circle_with_code`, `join_circle_by_code`, `regenerate_circle_code`, `leave_active_circle`, `say_aamiin_to_prayer`).
3. Open `Features/FaithCircle/Config/CircleConfig.swift` and paste your **Project URL** and **Anon Public Key**:
   ```swift
   private static let configuredSupabaseURL: String = "https://YOUR_PROJECT_REF.supabase.co"
   private static let configuredSupabaseAnonKey: String = "YOUR_SUPABASE_ANON_PUBLIC_KEY"
   ```
   > **Note on `supabase-swift` vs Built-In Transport:** `SupabaseCircleService` natively implements Supabase GoTrue Anonymous Auth, PostgREST RPC/CRUD, and Phoenix Realtime v2 (`postgres_changes` + `presence` WebSocket) directly over `URLSession`, so zero external Swift Package dependencies are required to build. If you also add `https://github.com/supabase/supabase-swift` via **File → Add Package Dependencies…**, `CircleServiceProtocol` is cleanly decoupled so you can swap or extend transports anytime.

---

## 2. Custom URL Scheme (`faithcircle://`) & Camera QR Permission (Already Wired in `project.yml`)

`project.yml` automatically registers the `faithcircle` URL scheme and QR scanner camera description in `Resources/Info.plist`:
- **URL Identifier:** `com.ivanaffriandi.alquran.faithcircle`
- **URL Scheme:** `faithcircle` (handles `faithcircle://join?code=XXXXXX`, `faithcircle://ayah/{surah}/{ayah}`, and `faithcircle://open`)
- **`NSCameraUsageDescription`:** `"Allow Al-Qur'an to scan a Faith Circle QR invite card."`

If editing manually in Xcode: select the **AlQuran** target → **Info → URL Types → `+`**, and set **URL Schemes** to `faithcircle`.

---

## 3. Home Screen Widget Target (`FaithCircleWidget`)

- **Default (Free Apple ID / Sideloadly Friendly):** `FaithCircleWidget` (`.systemSmall` and `.systemMedium`, plus `SayAamiinIntent` and `SendQuickNudgeIntent`) is already compiled into the `AlQuranWidgets` extension target (`project.yml`) and registered inside `AlQuranWidgetBundle`. Regenerate the Xcode project anytime with:
  ```bash
  xcodegen generate
  ```
- **Optional Standalone Widget Extension Target:** If you ever prefer a dedicated `FaithCircleWidgetExtension` target in Xcode:
  1. **File → New → Target… → Widget Extension** → name it `FaithCircleWidgetExtension`.
  2. Add `FaithCircleWidget/*.swift`, `CircleConfig.swift`, `FaithCircleModels.swift`, and `CircleWidgetCache.swift` to the target (plus `SayAamiinIntent` / `SendQuickNudgeIntent` to both the app and widget targets).
  3. Under **Build Settings → Active Compilation Conditions**, add `FAITH_CIRCLE_STANDALONE_WIDGET_EXTENSION`.

---

## 4. App Groups & Free Apple Provisioning Fallback

- `CircleConfig.appGroupID` defaults to `"group.com.ivanaffriandi.alquran"`.
- **Paid Apple Developer Account:** Keep `group.com.ivanaffriandi.alquran` enabled under **Signing & Capabilities → App Groups** on both `AlQuran` and `AlQuranWidgets`.
- **Free Apple ID / Sideloading:** No action required — `CircleWidgetCache` automatically mirrors snapshots across App Group file storage, Shared Keychain, `UserDefaults(suiteName:)`, and `UserDefaults.standard` fallback so the app and widget never crash even if App Group entitlements are stripped during sideload signing.
