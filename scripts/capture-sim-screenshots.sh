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

echo "=== 3. Finding Latest iPhone Pro Simulator ==="
SIM_LINE=$(xcrun simctl list devices available | grep -E "iPhone (17|16|15) Pro \(" | head -n 1 || true)
if [ -z "$SIM_LINE" ]; then
  SIM_LINE=$(xcrun simctl list devices available | grep -E "iPhone" | head -n 1)
fi
UDID=$(echo "$SIM_LINE" | sed -E 's/.*\(([0-9A-Fa-f-]+)\).*/\1/')
echo "Using Simulator: $SIM_LINE (UDID=$UDID)"

xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b

echo "=== 4. Building AlQuran for iOS Simulator ==="
ROOT_DIR="$(pwd)"
xcodebuild build \
  -project AlQuran.xcodeproj \
  -scheme AlQuran \
  -configuration Release \
  -sdk iphonesimulator \
  -destination "id=$UDID" \
  -derivedDataPath "$ROOT_DIR/build/DerivedDataSim" \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO

APP_BUNDLE="$ROOT_DIR/build/DerivedDataSim/Build/Products/Release-iphonesimulator/AlQuran.app"
if [ ! -d "$APP_BUNDLE" ]; then
  echo "ERROR: Simulator app bundle not found at $APP_BUNDLE"
  exit 1
fi

echo "=== 5. Installing App & Applying Clean Apple 9:41 Status Bar ==="
xcrun simctl install "$UDID" "$APP_BUNDLE"
xcrun simctl status_bar "$UDID" override \
  --time "9:41" \
  --dataNetwork wifi \
  --wifiMode active \
  --wifiBars 3 \
  --cellularMode active \
  --cellularBars 4 \
  --batteryState charged \
  --batteryLevel 100

OUT_DIR="$ROOT_DIR/mockups/raw-screens"
mkdir -p "$OUT_DIR"

capture_scene() {
  local scene="$1"
  local appearance="$2"
  echo "--- Capturing $scene ($appearance) ---"
  xcrun simctl terminate "$UDID" com.ivanaffriandi.alquran 2>/dev/null || true
  xcrun simctl ui "$UDID" appearance "$appearance"
  sleep 0.6
  SIMCTL_CHILD_QURAN_MOCKUP_SCENE="$scene" xcrun simctl launch "$UDID" com.ivanaffriandi.alquran >/dev/null
  sleep 4.2
  xcrun simctl io "$UDID" screenshot --type=png "$OUT_DIR/${scene}.png"
  xcrun simctl terminate "$UDID" com.ivanaffriandi.alquran 2>/dev/null || true
  ls -lh "$OUT_DIR/${scene}.png"
}

capture_scene "start_light"  "light"
capture_scene "start_dark"   "dark"
capture_scene "home_light"   "light"
capture_scene "home_madinah" "light"
capture_scene "home_dark"    "dark"
capture_scene "reader_light" "light"
capture_scene "reader_dark"  "dark"
capture_scene "agenda_light" "light"
capture_scene "journal_light" "light"

xcrun simctl shutdown "$UDID" 2>/dev/null || true
echo "=== All 9 real iOS Simulator screenshots captured cleanly! ==="
