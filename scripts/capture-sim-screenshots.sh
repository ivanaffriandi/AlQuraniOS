#!/usr/bin/env bash
set -euo pipefail

echo "=== 1. Selecting Latest Xcode 26 / 27 SDK ==="
LATEST_XCODE=$(ls -d /Applications/Xcode_27*.app /Applications/Xcode_26*.app /Applications/Xcode*.app 2>/dev/null | sort -V | tail -n 1 || true)
if [ -n "$LATEST_XCODE" ]; then
  sudo xcode-select -s "$LATEST_XCODE"
fi
xcodebuild -version

echo "=== 2. Generating AlQuran.xcodeproj ==="
command -v xcodegen >/dev/null 2>&1 || HOMEBREW_NO_AUTO_UPDATE=1 brew install xcodegen
xcodegen generate

ROOT_DIR="$(pwd)"
OUT_DIR="$ROOT_DIR/mockups/raw-screens"
mkdir -p "$OUT_DIR"

echo "=== 3. Finding Latest iPhone Pro Simulator ==="
IPHONE_LINE=$(xcrun simctl list devices available | grep -E "iPhone 17 Pro \(|iPhone 16 Pro \(|iPhone 15 Pro \(" | tail -n 1 || true)
if [ -z "$IPHONE_LINE" ]; then
  IPHONE_LINE=$(xcrun simctl list devices available | grep -E "iPhone .*Pro" | grep -v "Max" | tail -n 1 || true)
fi
if [ -z "$IPHONE_LINE" ]; then
  IPHONE_LINE=$(xcrun simctl list devices available | grep -E "iPhone" | tail -n 1)
fi
IPHONE_UDID=$(echo "$IPHONE_LINE" | sed -E 's/.*\(([0-9A-Fa-f-]+)\).*/\1/')
echo "Using iPhone Pro Simulator: $IPHONE_LINE (UDID=$IPHONE_UDID)"

xcrun simctl boot "$IPHONE_UDID" 2>/dev/null || true

echo "=== 4. Building AlQuran (Fast Debug Simulator Build) ==="
xcodebuild build \
  -project AlQuran.xcodeproj \
  -scheme AlQuran \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination "id=$IPHONE_UDID" \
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

echo "=== 5. Ensuring Simulator Ready, Installing App & Pre-Granting Permissions ==="
xcrun simctl bootstatus "$IPHONE_UDID" -b
xcrun simctl install "$IPHONE_UDID" "$APP_BUNDLE"

# Pre-grant CoreLocation & Microphone permissions so SpringBoard NEVER shows a permission dialog!
xcrun simctl privacy "$IPHONE_UDID" grant location com.ivanaffriandi.alquran || true
xcrun simctl privacy "$IPHONE_UDID" grant location-always com.ivanaffriandi.alquran || true
xcrun simctl privacy "$IPHONE_UDID" grant microphone com.ivanaffriandi.alquran || true
xcrun simctl location "$IPHONE_UDID" set -6.2088,106.8456 || true

xcrun simctl status_bar "$IPHONE_UDID" override \
  --time "9:41" \
  --dataNetwork wifi \
  --wifiMode active \
  --wifiBars 3 \
  --cellularMode active \
  --cellularBars 4 \
  --batteryState charged \
  --batteryLevel 100

# Warm up app once
SIMCTL_CHILD_QURAN_MOCKUP_SCENE="mist_home_light" xcrun simctl launch "$IPHONE_UDID" com.ivanaffriandi.alquran >/dev/null || true
sleep 3.2
xcrun simctl terminate "$IPHONE_UDID" com.ivanaffriandi.alquran 2>/dev/null || true
sleep 0.5

capture_batch() {
  local appearance="$1"
  shift
  echo "=== Switching Simulator Appearance to: $appearance ==="
  xcrun simctl ui "$IPHONE_UDID" appearance "$appearance"
  sleep 0.8

  for scene in "$@"; do
    local out_file="$OUT_DIR/${scene}.png"
    echo "--- Capturing ${scene}.png ($appearance) ---"
    xcrun simctl terminate "$IPHONE_UDID" com.ivanaffriandi.alquran 2>/dev/null || true
    sleep 0.45
    SIMCTL_CHILD_QURAN_MOCKUP_SCENE="$scene" xcrun simctl launch "$IPHONE_UDID" com.ivanaffriandi.alquran >/dev/null
    sleep 3.8
    xcrun simctl io "$IPHONE_UDID" screenshot --type=png "$out_file"
    ls -lh "$out_file"
  done
}

# Batch A: Missing Light Mode Pairs (Pure Light Mist & Dusk)
capture_batch "light" \
  "dusk_start_light" \
  "mist_start_light" \
  "mist_mushaf_light" \
  "dusk_icloud_light"

# Batch B: Missing Dark Mode Pairs (Pure Dark Mist & Dusk)
capture_batch "dark" \
  "dusk_home_dark" \
  "dusk_fasting_dark" \
  "mist_qibla_dark" \
  "mist_tajwid_dark" \
  "mist_habit_dark" \
  "mist_audio_qari_dark"

xcrun simctl terminate "$IPHONE_UDID" com.ivanaffriandi.alquran 2>/dev/null || true
xcrun simctl shutdown "$IPHONE_UDID" 2>/dev/null || true

echo "=== All Clean Mist & Dusk iPhone Pro Screenshots Captured! ==="
