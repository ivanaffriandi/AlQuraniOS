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

echo "=== 3. Finding iPad Pro & iPad mini (Duo Wide-Canvas) Simulators ==="
IPAD_LINE=$(xcrun simctl list devices available | grep -E "iPad Pro 13-inch|iPad Pro 11-inch|iPad Air 13-inch|iPad \(" | head -n 1 || true)
if [ -z "$IPAD_LINE" ]; then
  IPAD_LINE=$(xcrun simctl list devices available | grep -E "iPad" | head -n 1)
fi
IPAD_UDID=$(echo "$IPAD_LINE" | sed -E 's/.*\(([0-9A-Fa-f-]+)\).*/\1/')
echo "Using iPad Simulator: $IPAD_LINE (UDID=$IPAD_UDID)"

DUO_LINE=$(xcrun simctl list devices available | grep -E "iPad mini" | head -n 1 || true)
if [ -z "$DUO_LINE" ]; then
  DUO_LINE=$(xcrun simctl list devices available | grep -E "iPad Pro 11-inch|iPad Air 11-inch|iPad" | head -n 1)
fi
DUO_UDID=$(echo "$DUO_LINE" | sed -E 's/.*\(([0-9A-Fa-f-]+)\).*/\1/')
echo "Using Duo Wide-Canvas Simulator: $DUO_LINE (UDID=$DUO_UDID)"

echo "=== 4. Building AlQuran Universal (iPhone + iPad + Duo) for iOS Simulator ==="
xcodebuild build \
  -project AlQuran.xcodeproj \
  -scheme AlQuran \
  -configuration Release \
  -sdk iphonesimulator \
  -destination "id=$IPAD_UDID" \
  -derivedDataPath "$ROOT_DIR/build/DerivedDataSim" \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO

APP_BUNDLE="$ROOT_DIR/build/DerivedDataSim/Build/Products/Release-iphonesimulator/AlQuran.app"
if [ ! -d "$APP_BUNDLE" ]; then
  echo "ERROR: Simulator app bundle not found at $APP_BUNDLE"
  exit 1
fi

capture_on_device() {
  local udid="$1"
  local prefix="$2"
  shift 2
  xcrun simctl boot "$udid" 2>/dev/null || true
  xcrun simctl bootstatus "$udid" -b
  xcrun simctl install "$udid" "$APP_BUNDLE"
  xcrun simctl status_bar "$udid" override \
    --time "9:41" \
    --dataNetwork wifi \
    --wifiMode active \
    --wifiBars 3 \
    --cellularMode active \
    --cellularBars 4 \
    --batteryState charged \
    --batteryLevel 100

  for pair in "$@"; do
    local scene="${pair%%:*}"
    local appearance="${pair##*:}"
    echo "--- Capturing ${prefix}_${scene} ($appearance) ---"
    xcrun simctl terminate "$udid" com.ivanaffriandi.alquran 2>/dev/null || true
    xcrun simctl ui "$udid" appearance "$appearance"
    sleep 0.6
    SIMCTL_CHILD_QURAN_MOCKUP_SCENE="$scene" xcrun simctl launch "$udid" com.ivanaffriandi.alquran >/dev/null
    sleep 4.2
    xcrun simctl io "$udid" screenshot --type=png "$OUT_DIR/${prefix}_${scene}.png"
    xcrun simctl terminate "$udid" com.ivanaffriandi.alquran 2>/dev/null || true
    ls -lh "$OUT_DIR/${prefix}_${scene}.png"
  done

  xcrun simctl shutdown "$udid" 2>/dev/null || true
}

# Capture real iPad Pro screens
capture_on_device "$IPAD_UDID" "ipad" \
  "home_light:light" \
  "home_madinah:light" \
  "home_dark:dark" \
  "reader_light:light" \
  "reader_dark:dark" \
  "journal_light:light"

# Capture real Duo wide-canvas (compact foldable aspect) screens
capture_on_device "$DUO_UDID" "duo" \
  "home_light:light" \
  "home_madinah:light" \
  "home_dark:dark" \
  "reader_light:light" \
  "reader_dark:dark"

echo "=== All real iPad Pro & Duo Wide-Canvas screenshots captured cleanly! ==="
