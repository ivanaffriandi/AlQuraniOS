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

echo "=== 4. Packaging AlQuran.ipa for Physical iPhone (With Embedded App Group Entitlements for Live Widget Sync) ==="
cp -R "$APP_BUNDLE" "$ROOT_DIR/build/ipa-stage/Payload/AlQuran.app"
APPGROUP_ENT="$ROOT_DIR/build/appgroup-shared.entitlements"
cat > "$APPGROUP_ENT" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>com.apple.security.application-groups</key>
	<array>
		<string>group.com.ivanaffriandi.alquran</string>
	</array>
	<key>keychain-access-groups</key>
	<array>
		<string>$(AppIdentifierPrefix)com.ivanaffriandi.alquran</string>
		<string>$(AppIdentifierPrefix)com.ivanaffriandi.alquran.shared</string>
	</array>
</dict>
</plist>
EOF
if [ -d "$ROOT_DIR/build/ipa-stage/Payload/AlQuran.app/PlugIns/AlQuranWidgets.appex" ]; then
  codesign --force --sign - --entitlements "$APPGROUP_ENT" "$ROOT_DIR/build/ipa-stage/Payload/AlQuran.app/PlugIns/AlQuranWidgets.appex"
fi
codesign --force --sign - --entitlements "$APPGROUP_ENT" "$ROOT_DIR/build/ipa-stage/Payload/AlQuran.app"
(
  cd "$ROOT_DIR/build/ipa-stage"
  zip -qry "$ROOT_DIR/build/out/AlQuran.ipa" Payload
)
ls -lh "$ROOT_DIR/build/out/AlQuran.ipa"

echo "=== 5. Packaging Standalone 1-App-ID AlQuran-NoWidgets.ipa (Best for Sideloadly Free Apple ID) ==="
cp -R "$APP_BUNDLE" "$ROOT_DIR/build/ipa-nowidgets/Payload/AlQuran.app"
rm -rf "$ROOT_DIR/build/ipa-nowidgets/Payload/AlQuran.app/PlugIns"
codesign --force --sign - "$ROOT_DIR/build/ipa-nowidgets/Payload/AlQuran.app"
(
  cd "$ROOT_DIR/build/ipa-nowidgets"
  zip -qry "$ROOT_DIR/build/out/AlQuran-NoWidgets.ipa" Payload
)

echo "=== 6. Packaging Dedicated Sideloadable Legacy AlQuran-iOS8.ipa & AlQuran-iOS6.ipa ==="
bash "$ROOT_DIR/scripts/build-legacy-ipas.sh"

ls -lh "$ROOT_DIR/build/out/AlQuran.ipa" "$ROOT_DIR/build/out/AlQuran-NoWidgets.ipa" "$ROOT_DIR/build/out/AlQuran-iOS8.ipa" "$ROOT_DIR/build/out/AlQuran-iOS6.ipa"

