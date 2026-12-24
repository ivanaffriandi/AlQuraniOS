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

echo "=== 3. Finding iPhone Pro, iPad Pro & Duo Simulators ==="
IPHONE_LINE=$(xcrun simctl list devices available | grep -E "iPhone 17 Pro \(|iPhone 16 Pro \(|iPhone 15 Pro \(" | head -n 1 || true)
if [ -z "$IPHONE_LINE" ]; then
  IPHONE_LINE=$(xcrun simctl list devices available | grep -E "iPhone .*Pro" | grep -v "Max" | head -n 1 || true)
fi
if [ -z "$IPHONE_LINE" ]; then
  IPHONE_LINE=$(xcrun simctl list devices available | grep -E "iPhone" | head -n 1)
fi
IPHONE_UDID=$(echo "$IPHONE_LINE" | sed -E 's/.*\(([0-9A-Fa-f-]+)\).*/\1/')
echo "Using iPhone Pro Simulator: $IPHONE_LINE (UDID=$IPHONE_UDID)"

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
  -destination "id=$IPHONE_UDID" \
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
    local out_file
    if [ -n "$prefix" ]; then
      out_file="$OUT_DIR/${prefix}_${scene}.png"
    else
      out_file="$OUT_DIR/${scene}.png"
    fi
    echo "--- Capturing $(basename "$out_file") ($appearance) ---"
    xcrun simctl terminate "$udid" com.ivanaffriandi.alquran 2>/dev/null || true
    xcrun simctl ui "$udid" appearance "$appearance"
    sleep 0.35
    SIMCTL_CHILD_QURAN_MOCKUP_SCENE="$scene" xcrun simctl launch "$udid" com.ivanaffriandi.alquran >/dev/null
    sleep 2.8
    xcrun simctl io "$udid" screenshot --type=png "$out_file"
    xcrun simctl terminate "$udid" com.ivanaffriandi.alquran 2>/dev/null || true
    ls -lh "$out_file"
  done

  xcrun simctl shutdown "$udid" 2>/dev/null || true
}

# 1. Capture 100% Real iPhone Pro v4.9.44 Screens (Light & Dark across all features)
capture_on_device "$IPHONE_UDID" "" \
  "start_light:light" \
  "start_dark:dark" \
  "home_light:light" \
  "home_madinah:light" \
  "home_dark:dark" \
  "home_audio_dark:dark" \
  "reader_light:light" \
  "reader_dark:dark" \
  "mushaf_light:light" \
  "mushaf_dark:dark" \
  "prayer_light:light" \
  "prayer_dark:dark" \
  "adhkar_light:light" \
  "tasbih_light:light" \
  "tasbih_dark:dark" \
  "today_light:light" \
  "today_dark:dark" \
  "agenda_light:light" \
  "journal_light:light" \
  "journal_dark:dark" \
  "journal_editor_light:light" \
  "journal_editor_dark:dark" \
  "share_card_light:light" \
  "share_card_dark:dark" \
  "theme_light:light" \
  "theme_dark:dark" \
  "widgets_light:light" \
  "widgets_dark:dark" \
  "tajwid_light:light" \
  "settings_light:light" \
  "settings_dark:dark"

# 2. Capture Real iPad Pro v4.9.44 Screens
capture_on_device "$IPAD_UDID" "ipad" \
  "home_light:light" \
  "home_dark:dark" \
  "reader_light:light" \
  "reader_dark:dark" \
  "journal_light:light"

# 3. Capture Real Duo Wide-Canvas v4.9.44 Screens
capture_on_device "$DUO_UDID" "duo" \
  "home_madinah:light" \
  "home_dark:dark" \
  "reader_light:light"

echo "=== All 100% Real iOS 26 Simulator Screenshots Captured Cleanly! ==="
