#!/usr/bin/env bash
set -euo pipefail

echo "=== 1. Selecting Latest Xcode 26 / 27 SDK ==="
LATEST_XCODE=$(ls -d /Applications/Xcode_27*.app /Applications/Xcode_26*.app /Applications/Xcode*.app 2>/dev/null | sort -V | tail -n 1 || true)
if [ -n "$LATEST_XCODE" ]; then
  sudo xcode-select -s "$LATEST_XCODE"
fi
xcodebuild -version
swift --version

echo "=== 2. Generating AlQuran.xcodeproj via XcodeGen ==="
command -v xcodegen >/dev/null 2>&1 || brew install xcodegen
xcodegen generate

ROOT_DIR="$(pwd)"
rm -rf "$ROOT_DIR/build/out" "$ROOT_DIR/build/ipa-stage"
mkdir -p "$ROOT_DIR/build/out" "$ROOT_DIR/build/ipa-stage/Payload"

echo "=== 3. Building Physical iPhone ARM64 Archive (Unsigned for Sideloadly / Impactor / AltStore) ==="
xcodebuild archive \
  -project AlQuran.xcodeproj \
  -scheme AlQuran \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath "$ROOT_DIR/build/AlQuran-Unsigned.xcarchive" \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO

APP_BUNDLE="$ROOT_DIR/build/AlQuran-Unsigned.xcarchive/Products/Applications/AlQuran.app"
if [ ! -d "$APP_BUNDLE" ]; then
  xcodebuild build \
    -project AlQuran.xcodeproj \
    -scheme AlQuran \
    -sdk iphoneos \
    -configuration Release \
    -derivedDataPath "$ROOT_DIR/build/DerivedDataDevice" \
    CODE_SIGN_IDENTITY="" \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGNING_ALLOWED=NO
  APP_BUNDLE="$ROOT_DIR/build/DerivedDataDevice/Build/Products/Release-iphoneos/AlQuran.app"
fi

echo "=== 4. Packaging AlQuran.ipa for Physical iPhone ==="
cp -R "$APP_BUNDLE" "$ROOT_DIR/build/ipa-stage/Payload/AlQuran.app"
(
  cd "$ROOT_DIR/build/ipa-stage"
  zip -qry "$ROOT_DIR/build/out/AlQuran.ipa" Payload
)
ls -lh "$ROOT_DIR/build/out/AlQuran.ipa"

echo "=== 5. Building iOS Simulator Bundle ==="
xcodebuild build \
  -project AlQuran.xcodeproj \
  -scheme AlQuran \
  -sdk iphonesimulator \
  -destination "generic/platform=iOS Simulator" \
  -configuration Release \
  -derivedDataPath "$ROOT_DIR/build/DerivedDataSim" \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO

SIM_APP="$ROOT_DIR/build/DerivedDataSim/Build/Products/Release-iphonesimulator/AlQuran.app"
(
  cd "$ROOT_DIR/build/DerivedDataSim/Build/Products/Release-iphonesimulator"
  zip -qry "$ROOT_DIR/build/out/AlQuran-Simulator.app.zip" AlQuran.app
)
ls -lh "$ROOT_DIR/build/out/AlQuran-Simulator.app.zip"

echo "=== 6. Live iOS Simulator Launch & Runtime Crash Verification ==="
SIM_UDID=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
data = json.load(sys.stdin).get("devices", {})
for rt in sorted(data.keys(), reverse=True):
    if "iOS" not in rt:
        continue
    for d in data[rt]:
        if d.get("isAvailable") and "iPhone" in d.get("name", ""):
            print(d["udid"])
            sys.exit(0)
' || true)

if [ -n "$SIM_UDID" ] && [ -d "$SIM_APP" ]; then
  echo "Booting iPhone Simulator ($SIM_UDID) for runtime launch verification..."
  rm -f "$HOME/Library/Logs/DiagnosticReports"/AlQuran* 2>/dev/null || true
  xcrun simctl boot "$SIM_UDID" 2>/dev/null || true
  xcrun simctl bootstatus "$SIM_UDID" -b
  xcrun simctl install "$SIM_UDID" "$SIM_APP"

  dump_crash_and_fail() {
    sleep 3
    {
      echo "=========================================================="
      echo "error: CRASH DETECTED DURING SIMULATOR LAUNCH ($1)!"
      echo "=========================================================="
      echo "--- 1. Direct App Stdout / Stderr ---"
      cat "$ROOT_DIR/build/sim-stdout.log" 2>/dev/null || true
      cat "$ROOT_DIR/build/sim-stderr.log" 2>/dev/null || true
      echo "--- 2. Host & Simulator .ips / .crash Reports ---"
      find "$HOME/Library/Logs/DiagnosticReports" /Library/Logs/DiagnosticReports "$HOME/Library/Developer/CoreSimulator/Devices/$SIM_UDID/data/Library/Logs" \
        -type f \( -name "*AlQuran*" -o -name "*.ips" -o -name "*.crash" \) -mmin -5 2>/dev/null | while read -r ips; do
        echo ">>> FILE: $ips"
        head -n 220 "$ips" || true
      done
      echo "--- 3. ReportCrash / RunningBoard / SpringBoard Termination Logs ---"
      xcrun simctl spawn "$SIM_UDID" log show --last 35s \
        --predicate 'process == "ReportCrash" OR process == "runningboardd" OR process == "SpringBoard" OR process == "AlQuran"' \
        --style compact 2>/dev/null | grep -i -E "AlQuran|Exception|crash|signal|exit|reason|TRAP|ABRT|BAD_ACCESS|Fatal|fault|termination" -C 2 | tail -n 180 || true
    } | tee "$ROOT_DIR/build/sim-crash.txt"
    xcrun simctl shutdown "$SIM_UDID" 2>/dev/null || true
    exit 1
  }

  echo "--- Smoke Test A: Fresh Install Launch (Welcome Screen + Corpus Load) ---"
  : > "$ROOT_DIR/build/sim-stdout.log"
  : > "$ROOT_DIR/build/sim-stderr.log"
  OUT_A=$(xcrun simctl launch --stdout="$ROOT_DIR/build/sim-stdout.log" --stderr="$ROOT_DIR/build/sim-stderr.log" "$SIM_UDID" com.ivanaffriandi.alquran)
  echo "$OUT_A"
  PID_A=$(echo "$OUT_A" | awk -F': ' '{print $2}' | tr -d '[:space:]')
  sleep 5
  if [ -z "$PID_A" ] || ! kill -0 "$PID_A" 2>/dev/null; then
    dump_crash_and_fail "Fresh Install Welcome Flow"
  fi
  echo "Smoke Test A PASSED (PID $PID_A alive after 5s)."

  xcrun simctl terminate "$SIM_UDID" com.ivanaffriandi.alquran 2>/dev/null || true
  sleep 1

  echo "--- Smoke Test B: Onboarded Main TabView + Reader + Agenda Navigation ---"
  : > "$ROOT_DIR/build/sim-stdout.log"
  : > "$ROOT_DIR/build/sim-stderr.log"
  xcrun simctl spawn "$SIM_UDID" defaults write com.ivanaffriandi.alquran alquran.hasCompletedOnboarding -bool YES
  OUT_B=$(xcrun simctl launch --stdout="$ROOT_DIR/build/sim-stdout.log" --stderr="$ROOT_DIR/build/sim-stderr.log" "$SIM_UDID" com.ivanaffriandi.alquran)
  echo "$OUT_B"
  PID_B=$(echo "$OUT_B" | awk -F': ' '{print $2}' | tr -d '[:space:]')
  sleep 5
  if [ -z "$PID_B" ] || ! kill -0 "$PID_B" 2>/dev/null; then
    dump_crash_and_fail "Onboarded Main TabView Launch"
  fi

  xcrun simctl openurl "$SIM_UDID" "alquran://ayah/18/1"
  sleep 3
  xcrun simctl openurl "$SIM_UDID" "alquran://agenda"
  sleep 2

  if ! kill -0 "$PID_B" 2>/dev/null; then
    dump_crash_and_fail "Reader & Agenda Deep-Link Runtime"
  fi
  echo "Smoke Test B PASSED (PID $PID_B alive through Main TabView, Surah Reader & Agenda!)."

  xcrun simctl terminate "$SIM_UDID" com.ivanaffriandi.alquran 2>/dev/null || true
  xcrun simctl shutdown "$SIM_UDID" 2>/dev/null || true
else
  echo "Warning: No available iPhone simulator runtime found on runner; skipping simulator boot check."
fi

