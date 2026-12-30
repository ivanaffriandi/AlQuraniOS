#!/usr/bin/env bash
set -euo pipefail

STAGE="${1:-capture}"
SHARD="${2:-1}"

echo "=== Stage: $STAGE | Shard: $SHARD ==="
LATEST_XCODE=$(ls -d /Applications/Xcode_27*.app /Applications/Xcode_26*.app /Applications/Xcode*.app 2>/dev/null | sort -V | tail -n 1 || true)
if [ -n "$LATEST_XCODE" ]; then
  sudo xcode-select -s "$LATEST_XCODE"
fi
xcodebuild -version

ROOT_DIR="$(pwd)"

find_or_create_iphone_udid() {
  local line=""
  for pat in "iPhone 17 Pro (" "iPhone 16 Pro (" "iPhone 15 Pro (" "iPhone"; do
    line=$(xcrun simctl list devices available | grep -F "$pat" | grep -v "Max" | grep -v "Plus" | grep -E "\([0-9A-Fa-f]{8}-" | tail -n 1 || true)
    [ -n "$line" ] && break
  done
  if [ -z "$line" ]; then
    line=$(xcrun simctl list devices available | grep -E "iPhone.*\([0-9A-Fa-f]{8}-" | tail -n 1 || true)
  fi
  if [ -z "$line" ]; then
    local runtime devtype created
    runtime=$(xcrun simctl list runtimes | grep -i "iOS" | grep -v "unavailable" | tail -n 1 | sed -E 's/.*(com\.apple\.CoreSimulator\.SimRuntime\.iOS-[^ )]+).*/\1/' || true)
    devtype=$(xcrun simctl list devicetypes | grep -E "iPhone 17 Pro|iPhone 16 Pro|iPhone 15 Pro" | grep -v "Max" | tail -n 1 | sed -E 's/.*\((com\.apple\.CoreSimulator\.SimDeviceType\.[^)]+)\).*/\1/' || true)
    if [ -n "$runtime" ] && [ -n "$devtype" ]; then
      created=$(xcrun simctl create "Quran iPhone Pro Capture" "$devtype" "$runtime")
      echo "$created"
      return 0
    fi
  fi
  echo "$line" | sed -E 's/.*\(([0-9A-Fa-f-]+)\).*/\1/'
}

if [ "$STAGE" = "build" ]; then
  command -v xcodegen >/dev/null 2>&1 || HOMEBREW_NO_AUTO_UPDATE=1 brew install xcodegen
  xcodegen generate

  IPHONE_UDID=$(find_or_create_iphone_udid)
  echo "Building AlQuran for iPhone Simulator UDID=$IPHONE_UDID"

  xcodebuild build \
    -project AlQuran.xcodeproj \
    -scheme AlQuran \
    -configuration Debug \
    -destination "id=$IPHONE_UDID" \
    -derivedDataPath "$ROOT_DIR/build/DerivedDataIPhoneSim" \
    COMPILER_INDEX_STORE_ENABLE=NO \
    CODE_SIGN_IDENTITY="" \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGNING_ALLOWED=NO

  APP_BUNDLE="$ROOT_DIR/build/DerivedDataIPhoneSim/Build/Products/Debug-iphonesimulator/AlQuran.app"
  if [ ! -d "$APP_BUNDLE" ]; then
    echo "ERROR: Built app bundle not found at $APP_BUNDLE"
    exit 1
  fi
  # Remove embedded Watch bundle so iOS Simulator installs instantaneously without watchOS platform mount
  rm -rf "$APP_BUNDLE/Watch"
  mkdir -p "$ROOT_DIR/build/artifact"
  tar -cf "$ROOT_DIR/build/artifact/AlQuran-iphonesim.tar" -C "$(dirname "$APP_BUNDLE")" AlQuran.app
  ls -lh "$ROOT_DIR/build/artifact/AlQuran-iphonesim.tar"
  exit 0
fi

# === CAPTURE SHARD STAGE ===
APP_BUNDLE="$ROOT_DIR/build/simapp/AlQuran.app"
mkdir -p "$ROOT_DIR/build/simapp"
tar -xf "$ROOT_DIR/build/artifact/AlQuran-iphonesim.tar" -C "$ROOT_DIR/build/simapp"

IPHONE_UDID=$(find_or_create_iphone_udid)
echo "Booting iPhone Simulator UDID=$IPHONE_UDID for Shard $SHARD"
xcrun simctl boot "$IPHONE_UDID" 2>/dev/null || true
xcrun simctl bootstatus "$IPHONE_UDID" -b

xcrun simctl install "$IPHONE_UDID" "$APP_BUNDLE"

for svc in all location location-always microphone speech-recognition photos photos-add calendar reminders media-library contacts; do
  xcrun simctl privacy "$IPHONE_UDID" grant "$svc" com.ivanaffriandi.alquran 2>/dev/null || true
done
xcrun simctl location "$IPHONE_UDID" set -6.2088,106.8456 || true

xcrun simctl status_bar "$IPHONE_UDID" override \
  --time "9:41" \
  --dataNetwork wifi \
  --wifiMode active \
  --wifiBars 3 \
  --batteryState charged \
  --batteryLevel 100 || true

DATA_DIR=$(xcrun simctl get_app_container "$IPHONE_UDID" com.ivanaffriandi.alquran data)
mkdir -p "$DATA_DIR/Documents"
rm -f "$DATA_DIR/Documents/sim_ready.txt" "$DATA_DIR/Documents/sim_scene.txt" "$DATA_DIR/Documents/sim_ack.txt"

case "$SHARD" in
  1)
    SHARD_THEMES=("01_ivory:ivory" "02_madinah:madinah" "03_linen:linen")
    ;;
  2)
    SHARD_THEMES=("04_ink:ink" "05_fuchsia:fuchsia" "06_crimson:crimson")
    ;;
  3)
    SHARD_THEMES=("07_violet:violet" "08_cobalt:cobalt" "09_mist:mist")
    ;;
  4)
    SHARD_THEMES=("10_sage:sage" "11_dusk:dusk" "12_dune:dune")
    ;;
  5)
    SHARD_THEMES=("13_jumuah:jumuah" "14_ramadan:ramadan" "15_eid:eid")
    ;;
  *)
    echo "Unknown shard: $SHARD"
    exit 1
    ;;
esac

SECTION_FILTER="${SECTION_FILTER:-all}"
if [ "$SECTION_FILTER" = "patch_scroll_reset" ]; then
  IPHONE_SECTIONS=(
    "05_home_juz"
    "07_home_add_widgets_drawer"
    "08_home_audio_dock"
    "17_qibla_compass"
    "23_me_dashboard"
  )
elif [ "$SECTION_FILTER" = "patch_top3" ]; then
  IPHONE_SECTIONS=(
    "01_start_bismillah"
    "02_home_surah"
    "03_home_bento_widgets"
  )
else
  IPHONE_SECTIONS=(
    "01_start_bismillah"
    "02_home_surah"
    "03_home_bento_widgets"
    "04_home_scrolled_morph"
    "05_home_juz"
    "06_home_smart_search"
    "07_home_add_widgets_drawer"
    "08_home_audio_dock"
    "09_reader_ayah_tajwid"
    "10_reader_mushaf"
    "11_reader_tafsir_tadabbur"
    "12_reader_hifz_mode"
    "13_reader_display_font_drawer"
    "14_calendar_today"
    "15_prayer_times"
    "16_fasting_qadha"
    "17_qibla_compass"
    "18_adhkar_tasbih"
    "19_journal_timeline"
    "20_journal_editor"
    "21_journal_highlights"
    "22_journal_trash"
    "23_me_dashboard"
    "24_me_scrolled_streak_pill"
    "25_settings_overview"
    "26_settings_themes_atelier"
    "27_settings_apple_watch"
    "28_settings_tajwid_guide"
  )
fi

FIRST_THEME_RAW="${SHARD_THEMES[0]##*:}"
INIT_SCENE="iphone_theme__${FIRST_THEME_RAW}__light__02_home_surah"

xcrun simctl ui "$IPHONE_UDID" appearance "light" || true
SIMCTL_CHILD_QURAN_CAPTURE_DAEMON="1" SIMCTL_CHILD_QURAN_INITIAL_SCENE="$INIT_SCENE" xcrun simctl launch "$IPHONE_UDID" com.ivanaffriandi.alquran >/dev/null

for _ in $(seq 1 120); do
  [ -f "$DATA_DIR/Documents/sim_ready.txt" ] && break
  sleep 0.25
done
if [ ! -f "$DATA_DIR/Documents/sim_ready.txt" ]; then
  echo "ERROR: iPhone capture daemon did not report READY within 30s!"
  exit 1
fi
echo "iPhone Capture Daemon READY on Shard $SHARD!"

OUT_ROOT="$ROOT_DIR/mockups/raw-screens/iphone-themes"
mkdir -p "$OUT_ROOT"

for appearance in "light" "dark"; do
  echo "=== Shard $SHARD: Switching iPhone System Appearance -> $appearance ==="
  xcrun simctl ui "$IPHONE_UDID" appearance "$appearance" || true
  sleep 0.35

  for theme_entry in "${SHARD_THEMES[@]}"; do
    theme_folder="${theme_entry%%:*}"
    theme_raw="${theme_entry##*:}"
    dest_dir="$OUT_ROOT/$theme_folder/$appearance"
    mkdir -p "$dest_dir"

    for sec in "${IPHONE_SECTIONS[@]}"; do
      token="iphone_theme__${theme_raw}__${appearance}__${sec}"
      out_png="$dest_dir/${sec}.png"
      echo "--- [Shard $SHARD] $theme_folder ($appearance) -> ${sec}.png ---"
      rm -f "$DATA_DIR/Documents/sim_ack.txt"
      printf "%s" "$token" > "$DATA_DIR/Documents/sim_scene.txt"
      for _ in $(seq 1 250); do
        if [ "$(cat "$DATA_DIR/Documents/sim_ack.txt" 2>/dev/null || true)" = "$token" ]; then
          break
        fi
        sleep 0.08
      done
      sleep 0.14
      xcrun simctl io "$IPHONE_UDID" screenshot --type=png "$out_png"
    done
  done
done

xcrun simctl terminate "$IPHONE_UDID" com.ivanaffriandi.alquran 2>/dev/null || true
xcrun simctl shutdown "$IPHONE_UDID" 2>/dev/null || true

COUNT=$(find "$OUT_ROOT" -name "*.png" | wc -l | tr -d ' ')
echo "=== Shard $SHARD Complete: $COUNT Raw iPhone Screenshots Captured! ==="
