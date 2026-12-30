#!/usr/bin/env bash
set -euo pipefail

CAPTURE_MODE="${CAPTURE_MODE:-full}"
echo "=== CAPTURE_MODE: $CAPTURE_MODE ==="

echo "=== 1. Selecting Latest Xcode 26 / 27 SDK ==="
LATEST_XCODE=$(ls -d /Applications/Xcode_27*.app /Applications/Xcode_26*.app /Applications/Xcode*.app 2>/dev/null | sort -V | tail -n 1 || true)
if [ -n "$LATEST_XCODE" ]; then
  sudo xcode-select -s "$LATEST_XCODE"
fi
xcodebuild -version

if ! xcrun --sdk watchos --show-sdk-path >/dev/null 2>&1 || ! xcrun simctl list devices available | grep -q "Apple Watch"; then
  echo "=== Mounting watchOS SDK & Simulator Platform ==="
  xcodebuild -downloadPlatform watchOS || true
fi

echo "=== 2. Generating AlQuran.xcodeproj ==="
command -v xcodegen >/dev/null 2>&1 || HOMEBREW_NO_AUTO_UPDATE=1 brew install xcodegen
xcodegen generate

ROOT_DIR="$(pwd)"
IPAD_OUT_DIR="$ROOT_DIR/mockups/raw-screens/ipad"
WATCH_OUT_DIR="$ROOT_DIR/mockups/raw-screens/apple-watch"
WATCH_THEMES_OUT_DIR="$ROOT_DIR/mockups/raw-screens/apple-watch-themes"
VIDEO_OUT_DIR="$ROOT_DIR/mockups/raw-screens/videos"

if [ "$CAPTURE_MODE" = "full" ]; then
  rm -rf "$IPAD_OUT_DIR" "$WATCH_OUT_DIR" "$WATCH_THEMES_OUT_DIR" "$VIDEO_OUT_DIR"
  mkdir -p "$IPAD_OUT_DIR" "$WATCH_OUT_DIR" "$WATCH_THEMES_OUT_DIR" "$VIDEO_OUT_DIR"

  echo "=== 3. Finding or Creating Latest iPad Pro 13-inch Simulator ==="
  IPAD_LINE=$(xcrun simctl list devices available | grep -E "iPad Pro 13-inch.*\([0-9A-Fa-f]{8}-" | tail -n 1 || true)
  if [ -z "$IPAD_LINE" ]; then
    IPAD_LINE=$(xcrun simctl list devices available | grep -E "iPad Pro.*\([0-9A-Fa-f]{8}-" | tail -n 1 || true)
  fi
  if [ -z "$IPAD_LINE" ]; then
    IPAD_LINE=$(xcrun simctl list devices available | grep -E "iPad.*\([0-9A-Fa-f]{8}-" | tail -n 1 || true)
  fi
  if [ -z "$IPAD_LINE" ]; then
    IOS_RUNTIME=$(xcrun simctl list runtimes | grep -i "iOS" | grep -v "unavailable" | tail -n 1 | sed -E 's/.*(com\.apple\.CoreSimulator\.SimRuntime\.iOS-[^ )]+).*/\1/' || true)
    IPAD_DEVTYPE=$(xcrun simctl list devicetypes | grep -E "iPad Pro 13-inch|iPad Pro" | tail -n 1 | sed -E 's/.*\((com\.apple\.CoreSimulator\.SimDeviceType\.[^)]+)\).*/\1/' || true)
    if [ -n "$IOS_RUNTIME" ] && [ -n "$IPAD_DEVTYPE" ]; then
      CREATED_IPAD_UDID=$(xcrun simctl create "AlQuran iPad Pro Capture" "$IPAD_DEVTYPE" "$IOS_RUNTIME")
      IPAD_LINE="AlQuran iPad Pro Capture ($CREATED_IPAD_UDID)"
    fi
  fi
  IPAD_UDID=$(echo "$IPAD_LINE" | sed -E 's/.*\(([0-9A-Fa-f-]+)\).*/\1/')
  echo "Using iPad Simulator: $IPAD_LINE (UDID=$IPAD_UDID)"

  xcrun simctl boot "$IPAD_UDID" 2>/dev/null || true

  echo "=== 4. Building AlQuran for iPadOS 26 Simulator ==="
  xcodebuild build \
    -project AlQuran.xcodeproj \
    -scheme AlQuran \
    -configuration Debug \
    -destination "id=$IPAD_UDID" \
    -derivedDataPath "$ROOT_DIR/build/DerivedDataSim" \
    COMPILER_INDEX_STORE_ENABLE=NO \
    CODE_SIGN_IDENTITY="" \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGNING_ALLOWED=NO

  APP_BUNDLE="$ROOT_DIR/build/DerivedDataSim/Build/Products/Debug-iphonesimulator/AlQuran.app"
  if [ ! -d "$APP_BUNDLE" ]; then
    echo "ERROR: Simulator app bundle not found at $APP_BUNDLE"
    exit 1
  fi

  echo "=== 5. Ensuring iPad Simulator Ready, Installing App & Pre-Accepting ALL Permissions ==="
  xcrun simctl bootstatus "$IPAD_UDID" -b
  if [ -d "$APP_BUNDLE/Watch/AlQuranWatch.app" ]; then
    mkdir -p "$ROOT_DIR/build/ExtractedWatchSim"
    cp -R "$APP_BUNDLE/Watch/AlQuranWatch.app" "$ROOT_DIR/build/ExtractedWatchSim/AlQuranWatch.app" || true
  fi
  if ! xcrun simctl install "$IPAD_UDID" "$APP_BUNDLE"; then
    echo "Retrying iPad Simulator install without embedded Watch bundle..."
    rm -rf "$APP_BUNDLE/Watch"
    xcrun simctl install "$IPAD_UDID" "$APP_BUNDLE"
  fi

  for svc in all location location-always microphone speech-recognition photos photos-add calendar reminders media-library contacts; do
    xcrun simctl privacy "$IPAD_UDID" grant "$svc" com.ivanaffriandi.alquran 2>/dev/null || true
  done
  xcrun simctl location "$IPAD_UDID" set -6.2088,106.8456 || true

  xcrun simctl status_bar "$IPAD_UDID" override \
    --time "9:41" \
    --dataNetwork wifi \
    --wifiMode active \
    --wifiBars 3 \
    --batteryState charged \
    --batteryLevel 100 || true

  IPAD_DATA_DIR=$(xcrun simctl get_app_container "$IPAD_UDID" com.ivanaffriandi.alquran data)
  mkdir -p "$IPAD_DATA_DIR/Documents"
  rm -f "$IPAD_DATA_DIR/Documents/sim_ready.txt" "$IPAD_DATA_DIR/Documents/sim_scene.txt" "$IPAD_DATA_DIR/Documents/sim_ack.txt"

  echo "=== Launching Persistent In-Process iPad Capture Daemon (Zero Launch Splash + Sidebar Active!) ==="
  xcrun simctl ui "$IPAD_UDID" appearance "light" || true
  SIMCTL_CHILD_QURAN_CAPTURE_DAEMON="1" xcrun simctl launch "$IPAD_UDID" com.ivanaffriandi.alquran >/dev/null

  for _ in $(seq 1 120); do
    [ -f "$IPAD_DATA_DIR/Documents/sim_ready.txt" ] && break
    sleep 0.25
  done
  if [ ! -f "$IPAD_DATA_DIR/Documents/sim_ready.txt" ]; then
    echo "ERROR: iPad capture daemon did not report READY within 30s!"
    exit 1
  fi
  echo "iPad Capture Daemon READY!"

  capture_ipad_batch() {
    local appearance="$1"
    shift
    echo "=== Switching iPad Simulator Appearance to: $appearance ==="
    xcrun simctl ui "$IPAD_UDID" appearance "$appearance" || true
    sleep 0.5

    for scene in "$@"; do
      local out_file="$IPAD_OUT_DIR/${scene}.png"
      echo "--- Capturing iPad Raw Screen (Sidebar Active): ${scene}.png ($appearance) ---"
      rm -f "$IPAD_DATA_DIR/Documents/sim_ack.txt"
      printf "%s" "$scene" > "$IPAD_DATA_DIR/Documents/sim_scene.txt"
      for _ in $(seq 1 120); do
        if [ "$(cat "$IPAD_DATA_DIR/Documents/sim_ack.txt" 2>/dev/null || true)" = "$scene" ]; then
          break
        fi
        sleep 0.15
      done
      sleep 0.25
      xcrun simctl io "$IPAD_UDID" screenshot --type=png "$out_file"
      ls -lh "$out_file"
    done
  }

  capture_ipad_batch "light" \
    "ipad_01_start_bismillah_light" \
    "ipad_03_home_clean_surah_light" \
    "ipad_04_home_bento_widgets_light" \
    "ipad_06_home_juz_table_light" \
    "ipad_07_home_smart_search_light" \
    "ipad_08_home_add_widgets_drawer_light" \
    "ipad_09_home_audio_dock_light" \
    "ipad_10_reader_ayah_tajwid_light" \
    "ipad_12_reader_mushaf_light" \
    "ipad_14_reader_split_tafsir_light" \
    "ipad_16_reader_hifz_mode_light" \
    "ipad_17_reader_display_font_drawer_light" \
    "ipad_18_calendar_dual_pane_light" \
    "ipad_20_prayer_times_sky_light" \
    "ipad_23_adhkar_tasbih_light" \
    "ipad_24_journal_timeline_light" \
    "ipad_26_journal_editor_light" \
    "ipad_27_journal_highlights_light" \
    "ipad_28_journal_trash_light" \
    "ipad_29_me_dashboard_light" \
    "ipad_31_settings_overview_light" \
    "ipad_32_settings_themes_atelier_light" \
    "ipad_33_settings_apple_watch_studio_light" \
    "ipad_34_settings_tajwid_guide_light" \
    "ipad_35_settings_audio_qari_light"

  capture_ipad_batch "dark" \
    "ipad_02_start_bismillah_dark" \
    "ipad_05_home_bento_widgets_dark" \
    "ipad_11_reader_ayah_tajwid_dark" \
    "ipad_13_reader_mushaf_dark" \
    "ipad_15_reader_split_tafsir_dark" \
    "ipad_19_calendar_dual_pane_dark" \
    "ipad_21_fasting_qadha_horizon_dark" \
    "ipad_22_qibla_compass_drawer_dark" \
    "ipad_25_journal_timeline_dark" \
    "ipad_30_me_dashboard_dark" \
    "ipad_36_special_ramadan_overlay_dark"

  echo "=== Recording Full Interactive iPadOS 26 Usage Simulation Video ==="
  xcrun simctl ui "$IPAD_UDID" appearance "light" || true
  sleep 0.4
  rm -f "$IPAD_DATA_DIR/Documents/sim_ack.txt"
  printf "%s" "ipad_01_start_bismillah_light" > "$IPAD_DATA_DIR/Documents/sim_scene.txt"
  for _ in $(seq 1 120); do
    if [ "$(cat "$IPAD_DATA_DIR/Documents/sim_ack.txt" 2>/dev/null || true)" = "ipad_01_start_bismillah_light" ]; then
      break
    fi
    sleep 0.15
  done
  sleep 0.3

  IPAD_VIDEO_OUT="$VIDEO_OUT_DIR/ipad_usage_simulation.mp4"
  xcrun simctl io "$IPAD_UDID" recordVideo --codec=h264 --force "$IPAD_VIDEO_OUT" >/tmp/ipad_rec.log 2>&1 &
  IPAD_REC_PID=$!
  sleep 1.1

  rm -f "$IPAD_DATA_DIR/Documents/sim_ack.txt"
  printf "%s" "__RUN_IPAD_USAGE_TOUR__" > "$IPAD_DATA_DIR/Documents/sim_scene.txt"
  for _ in $(seq 1 360); do
    if [ "$(cat "$IPAD_DATA_DIR/Documents/sim_ack.txt" 2>/dev/null || true)" = "__RUN_IPAD_USAGE_TOUR__" ]; then
      break
    fi
    sleep 0.25
  done
  sleep 0.6
  kill -INT "$IPAD_REC_PID" 2>/dev/null || true
  wait "$IPAD_REC_PID" 2>/dev/null || true
  ls -lh "$IPAD_VIDEO_OUT"

  xcrun simctl terminate "$IPAD_UDID" com.ivanaffriandi.alquran 2>/dev/null || true
  xcrun simctl shutdown "$IPAD_UDID" 2>/dev/null || true
else
  rm -rf "$WATCH_THEMES_OUT_DIR"
  mkdir -p "$WATCH_THEMES_OUT_DIR"
fi

echo "=== 6. Finding or Creating Latest Apple Watch Simulator (watchOS 26) ==="
WATCH_LINE=$(xcrun simctl list devices available | grep -E "Apple Watch Series (11|10|9).*\([0-9A-Fa-f]{8}-" | tail -n 1 || true)
if [ -z "$WATCH_LINE" ]; then
  WATCH_LINE=$(xcrun simctl list devices available | grep -E "Apple Watch Ultra.*\([0-9A-Fa-f]{8}-" | tail -n 1 || true)
fi
if [ -z "$WATCH_LINE" ]; then
  WATCH_LINE=$(xcrun simctl list devices available | grep -E "Apple Watch.*\([0-9A-Fa-f]{8}-" | tail -n 1 || true)
fi
if [ -z "$WATCH_LINE" ]; then
  WATCH_RUNTIME=$(xcrun simctl list runtimes | grep -i "watchOS" | grep -v "unavailable" | tail -n 1 | sed -E 's/.*(com\.apple\.CoreSimulator\.SimRuntime\.watchOS-[^ )]+).*/\1/' || true)
  WATCH_DEVTYPE=$(xcrun simctl list devicetypes | grep -E "Apple Watch Series (11|10|9)|Apple Watch Ultra|Apple Watch" | tail -n 1 | sed -E 's/.*\((com\.apple\.CoreSimulator\.SimDeviceType\.[^)]+)\).*/\1/' || true)
  if [ -n "$WATCH_RUNTIME" ] && [ -n "$WATCH_DEVTYPE" ]; then
    CREATED_WATCH_UDID=$(xcrun simctl create "AlQuran Apple Watch Capture" "$WATCH_DEVTYPE" "$WATCH_RUNTIME")
    WATCH_LINE="AlQuran Apple Watch Capture ($CREATED_WATCH_UDID)"
  fi
fi

if [ -z "$WATCH_LINE" ]; then
  echo "ERROR: No Apple Watch simulator runtime available!"
  exit 1
fi

WATCH_UDID=$(echo "$WATCH_LINE" | sed -E 's/.*\(([0-9A-Fa-f-]+)\).*/\1/')
echo "Using Apple Watch Simulator: $WATCH_LINE (UDID=$WATCH_UDID)"

xcrun simctl boot "$WATCH_UDID" 2>/dev/null || true

WATCH_APP_BUNDLE="$ROOT_DIR/build/DerivedDataSim/Build/Products/Debug-watchsimulator/AlQuranWatch.app"
if [ ! -d "$WATCH_APP_BUNDLE" ] && [ -d "$ROOT_DIR/build/ExtractedWatchSim/AlQuranWatch.app" ]; then
  WATCH_APP_BUNDLE="$ROOT_DIR/build/ExtractedWatchSim/AlQuranWatch.app"
fi
if [ ! -d "$WATCH_APP_BUNDLE" ]; then
  echo "=== Building AlQuranWatch Target for watchOS Simulator ==="
  xcodebuild build \
    -project AlQuran.xcodeproj \
    -target AlQuranWatch \
    -configuration Debug \
    -sdk watchsimulator \
    ARCHS="$(uname -m)" \
    ONLY_ACTIVE_ARCH=YES \
    CONFIGURATION_BUILD_DIR="$ROOT_DIR/build/WatchSimProducts" \
    COMPILER_INDEX_STORE_ENABLE=NO \
    CODE_SIGN_IDENTITY="" \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGNING_ALLOWED=NO
  WATCH_APP_BUNDLE="$ROOT_DIR/build/WatchSimProducts/AlQuranWatch.app"
fi

if [ ! -d "$WATCH_APP_BUNDLE" ]; then
  echo "ERROR: Watch simulator app bundle not found at $WATCH_APP_BUNDLE"
  exit 1
fi

echo "=== 7. Ensuring Watch Simulator Ready, Installing App & Pre-Accepting ALL Permissions ==="
xcrun simctl bootstatus "$WATCH_UDID" -b
xcrun simctl install "$WATCH_UDID" "$WATCH_APP_BUNDLE"

for svc in all location location-always microphone calendar reminders; do
  xcrun simctl privacy "$WATCH_UDID" grant "$svc" com.ivanaffriandi.alquran.watchkitapp 2>/dev/null || true
done
xcrun simctl location "$WATCH_UDID" set -6.2088,106.8456 || true

WATCH_DATA_DIR=$(xcrun simctl get_app_container "$WATCH_UDID" com.ivanaffriandi.alquran.watchkitapp data)
mkdir -p "$WATCH_DATA_DIR/Documents"
rm -f "$WATCH_DATA_DIR/Documents/sim_ready.txt" "$WATCH_DATA_DIR/Documents/sim_scene.txt" "$WATCH_DATA_DIR/Documents/sim_ack.txt"

echo "=== Launching Persistent In-Process Apple Watch Capture Daemon (Zero Launch Spinner!) ==="
SIMCTL_CHILD_WATCH_CAPTURE_DAEMON="1" xcrun simctl launch "$WATCH_UDID" com.ivanaffriandi.alquran.watchkitapp >/dev/null

for _ in $(seq 1 120); do
  [ -f "$WATCH_DATA_DIR/Documents/sim_ready.txt" ] && break
  sleep 0.25
done
if [ ! -f "$WATCH_DATA_DIR/Documents/sim_ready.txt" ]; then
  echo "ERROR: Apple Watch capture daemon did not report READY within 30s!"
  exit 1
fi
echo "Apple Watch Capture Daemon READY!"

if [ "$CAPTURE_MODE" = "full" ]; then
  WATCH_SCENES=(
    "watch_01_home_emerald_rawdah"
    "watch_02_home_pure_white"
    "watch_03_home_soft_pink"
    "watch_04_home_rose_fuchsia"
    "watch_05_home_pure_oled"
    "watch_06_reader_full_mode_emerald"
    "watch_07_reader_mushaf_continuous_white"
    "watch_08_reader_mushaf_continuous_sapphire"
    "watch_09_reader_meaning_mode_amber"
    "watch_10_reader_scrolled_top_blur"
    "watch_11_reader_surah_picker_sheet"
    "watch_12_dzikir_cosmos_moon_counter"
    "watch_13_dzikir_full_moon_milestone"
    "watch_14_dzikir_phrase_picker_overlay"
  )

  for wscene in "${WATCH_SCENES[@]}"; do
    wout="$WATCH_OUT_DIR/${wscene}.png"
    echo "--- Capturing Apple Watch Raw Screen: ${wscene}.png ---"
    rm -f "$WATCH_DATA_DIR/Documents/sim_ack.txt"
    printf "%s" "$wscene" > "$WATCH_DATA_DIR/Documents/sim_scene.txt"
    for _ in $(seq 1 80); do
      if [ "$(cat "$WATCH_DATA_DIR/Documents/sim_ack.txt" 2>/dev/null || true)" = "$wscene" ]; then
        break
      fi
      sleep 0.12
    done
    sleep 0.16
    xcrun simctl io "$WATCH_UDID" screenshot --type=png "$wout"
    ls -lh "$wout"
  done
fi

echo "=== 8. Capturing ALL 9 Apple Watch Theme Colors Across ALL 11 Sections (99 Raw Screenshots) ==="
WATCH_THEMES=(
  "01_pure_white:pureWhite"
  "02_pure_oled:pureOLED"
  "03_blossom_pink:softPink"
  "04_fuchsia:rosePink"
  "05_ruby_red:crimsonDawn"
  "06_amber_gold:amberSahara"
  "07_emerald:emeraldRawdah"
  "08_sapphire:sapphireFajr"
  "09_violet:violetLayl"
)

WATCH_THEME_SECTIONS=(
  "01_home_top"
  "02_home_scrolled_blur"
  "03_reader_full"
  "04_reader_scrolled_blur"
  "05_reader_mushaf"
  "06_reader_meaning"
  "07_reader_mode_banner"
  "08_reader_surah_picker"
  "09_dzikir_moon_counter"
  "10_dzikir_full_moon_milestone"
  "11_dzikir_phrase_picker"
)

for theme_entry in "${WATCH_THEMES[@]}"; do
  theme_folder="${theme_entry%%:*}"
  theme_raw="${theme_entry##*:}"
  mkdir -p "$WATCH_THEMES_OUT_DIR/$theme_folder"

  for section_key in "${WATCH_THEME_SECTIONS[@]}"; do
    scene_token="theme__${theme_raw}__${section_key}"
    out_png="$WATCH_THEMES_OUT_DIR/$theme_folder/${section_key}.png"
    echo "--- Capturing [$theme_folder] -> ${section_key}.png ($scene_token) ---"
    rm -f "$WATCH_DATA_DIR/Documents/sim_ack.txt"
    printf "%s" "$scene_token" > "$WATCH_DATA_DIR/Documents/sim_scene.txt"
    for _ in $(seq 1 90); do
      if [ "$(cat "$WATCH_DATA_DIR/Documents/sim_ack.txt" 2>/dev/null || true)" = "$scene_token" ]; then
        break
      fi
      sleep 0.10
    done
    sleep 0.15
    xcrun simctl io "$WATCH_UDID" screenshot --type=png "$out_png"
    ls -lh "$out_png"
  done
done

if [ "$CAPTURE_MODE" = "full" ]; then
  echo "=== Recording Full Interactive watchOS 26 Usage Simulation Video ==="
  WATCH_VIDEO_OUT="$VIDEO_OUT_DIR/apple_watch_usage_simulation.mp4"
  xcrun simctl io "$WATCH_UDID" recordVideo --codec=h264 --force "$WATCH_VIDEO_OUT" >/tmp/watch_rec.log 2>&1 &
  WATCH_REC_PID=$!
  sleep 1.2

  WATCH_SAMPLER_PID=""
  if ! kill -0 "$WATCH_REC_PID" 2>/dev/null; then
    echo "simctl recordVideo exited early on watchOS; activating live framebuffer sampler -> H.264 MP4..."
    cat /tmp/watch_rec.log 2>/dev/null || true
    rm -rf /tmp/watch_tour_frames
    mkdir -p /tmp/watch_tour_frames
    (
      fidx=0
      while [ ! -f /tmp/watch_tour_done ]; do
        fname=$(printf "/tmp/watch_tour_frames/frame_%04d.png" "$fidx")
        xcrun simctl io "$WATCH_UDID" screenshot --type=png "$fname" >/dev/null 2>&1 || true
        fidx=$((fidx + 1))
        sleep 0.08
      done
    ) &
    WATCH_SAMPLER_PID=$!
  fi

  rm -f "$WATCH_DATA_DIR/Documents/sim_ack.txt" /tmp/watch_tour_done
  printf "%s" "__RUN_WATCH_USAGE_TOUR__" > "$WATCH_DATA_DIR/Documents/sim_scene.txt"
  for _ in $(seq 1 300); do
    if [ "$(cat "$WATCH_DATA_DIR/Documents/sim_ack.txt" 2>/dev/null || true)" = "__RUN_WATCH_USAGE_TOUR__" ]; then
      break
    fi
    sleep 0.25
  done
  sleep 0.6

  if [ -n "$WATCH_SAMPLER_PID" ]; then
    touch /tmp/watch_tour_done
    wait "$WATCH_SAMPLER_PID" 2>/dev/null || true
    command -v ffmpeg >/dev/null 2>&1 || HOMEBREW_NO_AUTO_UPDATE=1 brew install ffmpeg
    ffmpeg -y -framerate 8 -i /tmp/watch_tour_frames/frame_%04d.png -vf "scale=trunc(iw/2)*2:trunc(ih/2)*2" -c:v libx264 -pix_fmt yuv420p -movflags +faststart "$WATCH_VIDEO_OUT"
  else
    kill -INT "$WATCH_REC_PID" 2>/dev/null || true
    wait "$WATCH_REC_PID" 2>/dev/null || true
    cat /tmp/watch_rec.log 2>/dev/null || true
  fi
  ls -lh "$WATCH_VIDEO_OUT"
fi

xcrun simctl terminate "$WATCH_UDID" com.ivanaffriandi.alquran.watchkitapp 2>/dev/null || true
xcrun simctl shutdown "$WATCH_UDID" 2>/dev/null || true

TOTAL_WATCH_THEME_PNGS=$(find "$WATCH_THEMES_OUT_DIR" -name "*.png" | wc -l | tr -d ' ')
echo "=== Apple Watch Theme Matrix Capture Complete: ${TOTAL_WATCH_THEME_PNGS} Raw watchOS 26 Screenshots! ==="
