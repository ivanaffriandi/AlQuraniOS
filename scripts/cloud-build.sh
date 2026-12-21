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
command -v xcodegen >/dev/null 2>&1 || HOMEBREW_NO_AUTO_UPDATE=1 brew install xcodegen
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

(
  cd "$ROOT_DIR/build/DerivedDataSim/Build/Products/Release-iphonesimulator"
  zip -qry "$ROOT_DIR/build/out/AlQuran-Simulator.app.zip" AlQuran.app
)
ls -lh "$ROOT_DIR/build/out/AlQuran-Simulator.app.zip"

