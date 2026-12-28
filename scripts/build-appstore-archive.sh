#!/usr/bin/env bash
set -euo pipefail

# Build a signed App Store Connect (.xcarchive + .ipa) once Apple Developer Team ID is ready.
# Usage:
#   TEAM_ID="ABCDE12345" bash scripts/build-appstore-archive.sh

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [[ -z "${TEAM_ID:-}" ]]; then
  echo "Error: Set your 10-character Apple Developer Team ID first:"
  echo "  TEAM_ID=\"YOURTEAMID\" bash scripts/build-appstore-archive.sh"
  exit 1
fi

BUILD_DIR="$ROOT_DIR/build/AppStore"
ARCHIVE_PATH="$BUILD_DIR/AlQuran.xcarchive"
EXPORT_DIR="$BUILD_DIR/Export"
EXPORT_PLIST="$BUILD_DIR/ExportOptions.plist"

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

echo "==> Generating Xcode project via XcodeGen..."
xcodegen generate

cat > "$EXPORT_PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key>
  <string>app-store-connect</string>
  <key>teamID</key>
  <string>${TEAM_ID}</string>
  <key>signingStyle</key>
  <string>automatic</string>
  <key>uploadSymbols</key>
  <true/>
  <key>manageAppVersionAndBuildNumber</key>
  <false/>
</dict>
</plist>
EOF

echo "==> Archiving Release build for App Store Connect (Team: $TEAM_ID)..."
xcodebuild archive \
  -project AlQuran.xcodeproj \
  -scheme AlQuran \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -archivePath "$ARCHIVE_PATH" \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  CODE_SIGN_STYLE=Automatic \
  -allowProvisioningUpdates

echo "==> Exporting App Store .ipa..."
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE_PATH" \
  -exportPath "$EXPORT_DIR" \
  -exportOptionsPlist "$EXPORT_PLIST" \
  -allowProvisioningUpdates

echo ""
echo "Done! App Store archive & IPA ready:"
echo "  Archive : $ARCHIVE_PATH"
echo "  IPA     : $EXPORT_DIR/AlQuran.ipa"
echo "Open '$ARCHIVE_PATH' in Xcode Organizer or drag '$EXPORT_DIR/AlQuran.ipa' into Apple Transporter."
