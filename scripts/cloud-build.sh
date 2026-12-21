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
rm -rf "$ROOT_DIR/build/out" "$ROOT_DIR/build/ipa-stage" "$ROOT_DIR/build/ipa-nowidgets"
mkdir -p "$ROOT_DIR/build/out" "$ROOT_DIR/build/ipa-stage/Payload" "$ROOT_DIR/build/ipa-nowidgets/Payload"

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

echo "=== 5. Packaging Standalone 1-App-ID AlQuran-NoWidgets.ipa (Best for Sideloadly Free Apple ID) ==="
cp -R "$APP_BUNDLE" "$ROOT_DIR/build/ipa-nowidgets/Payload/AlQuran.app"
rm -rf "$ROOT_DIR/build/ipa-nowidgets/Payload/AlQuran.app/PlugIns"
(
  cd "$ROOT_DIR/build/ipa-nowidgets"
  zip -qry "$ROOT_DIR/build/out/AlQuran-NoWidgets.ipa" Payload
)
ls -lh "$ROOT_DIR/build/out/AlQuran.ipa" "$ROOT_DIR/build/out/AlQuran-NoWidgets.ipa"

