#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

# Prefer Xcode 15.x toolchain when available (provides -ld_classic + armv7/armv7s/arm64 slices for genuine 32-bit iOS 6 & universal iOS 8 builds)
LEGACY_DEV_DIR=""
for CAND in /Applications/Xcode_15*.app/Contents/Developer /Applications/Xcode-15*.app/Contents/Developer /Applications/Xcode.app/Contents/Developer; do
  if [ -d "$CAND" ]; then
    VER_STR=$(DEVELOPER_DIR="$CAND" xcodebuild -version 2>/dev/null | head -n 1 || true)
    if echo "$VER_STR" | grep -q "Xcode 15"; then
      LEGACY_DEV_DIR="$CAND"
      break
    fi
  fi
done

if [ -n "$LEGACY_DEV_DIR" ]; then
  export DEVELOPER_DIR="$LEGACY_DEV_DIR"
fi

echo "=== Legacy Toolchain ==="
xcodebuild -version
SDK_PATH="$(xcrun --sdk iphoneos --show-sdk-path)"
CLANG="$(xcrun --sdk iphoneos -f clang)"
STRIP_BIN="$(xcrun --sdk iphoneos -f strip)"

VER=$(grep 'MARKETING_VERSION:' project.yml | head -n 1 | sed -E 's/.*"([^"]+)".*/\1/')
BUILD_NUM=$(grep 'CURRENT_PROJECT_VERSION:' project.yml | head -n 1 | sed -E 's/.*"([^"]+)".*/\1/')
VER="${VER:-4.9.59}"
BUILD_NUM="${BUILD_NUM:-109}"

PREBUILT_DIR="$ROOT_DIR/Legacy/prebuilt"
STAGE_ROOT="$ROOT_DIR/build/legacy-stage"
OUT_DIR="$ROOT_DIR/build/out"
rm -rf "$STAGE_ROOT"
mkdir -p "$STAGE_ROOT/assets" "$OUT_DIR" "$PREBUILT_DIR"

SRC_FILES=(
  "Legacy/Shared/AQLegacyCore.h"
  "Legacy/Shared/AQLegacyCore.m"
  "Legacy/iOS8/AQiOS8App.m"
  "Legacy/iOS6/AQiOS6App.m"
)

# 1. Generate Crisp Legacy Home Screen Icons + Full-Resolution Launch Images (Prevents 3.5" Letterboxing on iPhone 5 / 6 / 6 Plus!)
MASTER_ICON=$(ls "$ROOT_DIR"/Resources/Assets.xcassets/AppIcon.appiconset/*.png 2>/dev/null | head -n 1 || true)
cat > "$STAGE_ROOT/gen_assets.m" <<'EOF'
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <ImageIO/ImageIO.h>

static void writeSolidLaunchPNG(NSString *path, int w, int h, CGFloat r, CGFloat g, CGFloat b) {
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(NULL, (size_t)w, (size_t)h, 8, (size_t)(w * 4), cs, kCGImageAlphaPremultipliedLast);
    CGFloat comps[] = { r, g, b, 1.0, r * 0.94, g * 0.94, b * 0.92, 1.0 };
    CGFloat locs[] = { 0.0, 1.0 };
    CGGradientRef grad = CGGradientCreateWithColorComponents(cs, comps, locs, 2);
    CGContextDrawLinearGradient(ctx, grad, CGPointMake(0, h), CGPointMake(0, 0), 0);
    CGGradientRelease(grad);

    CGImageRef img = CGBitmapContextCreateImage(ctx);
    CFURLRef url = (__bridge CFURLRef)[NSURL fileURLWithPath:path];
    CGImageDestinationRef dest = CGImageDestinationCreateWithURL(url, CFSTR("public.png"), 1, NULL);
    CGImageDestinationAddImage(dest, img, NULL);
    CGImageDestinationFinalize(dest);
    CFRelease(dest);
    CGImageRelease(img);
    CGContextRelease(ctx);
    CGColorSpaceRelease(cs);
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc < 2) return 1;
        NSString *dir = [NSString stringWithUTF8String:argv[1]];
        writeSolidLaunchPNG([dir stringByAppendingPathComponent:@"ios6_Default.png"], 320, 480, 0.984, 0.962, 0.908);
        writeSolidLaunchPNG([dir stringByAppendingPathComponent:@"ios6_Default@2x.png"], 640, 960, 0.984, 0.962, 0.908);
        writeSolidLaunchPNG([dir stringByAppendingPathComponent:@"ios6_Default-568h@2x.png"], 640, 1136, 0.984, 0.962, 0.908);
        writeSolidLaunchPNG([dir stringByAppendingPathComponent:@"ios6_Default-Portrait~ipad.png"], 768, 1024, 0.984, 0.962, 0.908);

        writeSolidLaunchPNG([dir stringByAppendingPathComponent:@"ios8_Default.png"], 320, 480, 0.965, 0.968, 0.980);
        writeSolidLaunchPNG([dir stringByAppendingPathComponent:@"ios8_Default@2x.png"], 640, 960, 0.965, 0.968, 0.980);
        writeSolidLaunchPNG([dir stringByAppendingPathComponent:@"ios8_Default-568h@2x.png"], 640, 1136, 0.965, 0.968, 0.980);
        writeSolidLaunchPNG([dir stringByAppendingPathComponent:@"ios8_Default-667h@2x.png"], 750, 1334, 0.965, 0.968, 0.980);
        writeSolidLaunchPNG([dir stringByAppendingPathComponent:@"ios8_Default-736h@3x.png"], 1242, 2208, 0.965, 0.968, 0.980);
        writeSolidLaunchPNG([dir stringByAppendingPathComponent:@"ios8_Default-Portrait~ipad.png"], 768, 1024, 0.965, 0.968, 0.980);
    }
    return 0;
}
EOF
xcrun --sdk macosx clang -fobjc-arc "$STAGE_ROOT/gen_assets.m" -framework Foundation -framework CoreGraphics -framework ImageIO -o "$STAGE_ROOT/gen_assets"
"$STAGE_ROOT/gen_assets" "$STAGE_ROOT/assets"

populate_icons() {
  local APP_DIR="$1"
  if [ -n "$MASTER_ICON" ] && [ -f "$MASTER_ICON" ]; then
    sips -z 57 57   "$MASTER_ICON" --out "$APP_DIR/Icon.png" >/dev/null
    sips -z 114 114 "$MASTER_ICON" --out "$APP_DIR/Icon@2x.png" >/dev/null
    sips -z 72 72   "$MASTER_ICON" --out "$APP_DIR/Icon-72.png" >/dev/null
    sips -z 144 144 "$MASTER_ICON" --out "$APP_DIR/Icon-72@2x.png" >/dev/null
    sips -z 120 120 "$MASTER_ICON" --out "$APP_DIR/Icon-60@2x.png" >/dev/null
    sips -z 180 180 "$MASTER_ICON" --out "$APP_DIR/Icon-60@3x.png" >/dev/null
    sips -z 76 76   "$MASTER_ICON" --out "$APP_DIR/Icon-76.png" >/dev/null
    sips -z 152 152 "$MASTER_ICON" --out "$APP_DIR/Icon-76@2x.png" >/dev/null
  fi
}

# ==============================================================================
# 2. Compile or Verify Source-Locked 32/64-bit Mach-O Binaries
# ==============================================================================
IOS8_STAGE="$STAGE_ROOT/ipa-ios8/Payload/AlQuran.app"
IOS6_STAGE="$STAGE_ROOT/ipa-ios6/Payload/AlQuran.app"
mkdir -p "$IOS8_STAGE" "$IOS6_STAGE"

if "$CLANG" -isysroot "$SDK_PATH" -Wl,-ld_classic -arch armv7 -arch armv7s -arch arm64 -miphoneos-version-min=8.0 -fno-objc-arc \
  "$ROOT_DIR/Legacy/Shared/AQLegacyCore.m" "$ROOT_DIR/Legacy/iOS8/AQiOS8App.m" \
  -framework Foundation -framework UIKit -framework CoreGraphics -framework QuartzCore \
  -framework AVFoundation -framework AudioToolbox -framework CoreLocation \
  -Werror=unguarded-availability -Os \
  -o "$IOS8_STAGE/AlQuran" 2>"$STAGE_ROOT/ios8_compile.log" && \
  "$CLANG" -isysroot "$SDK_PATH" -Wl,-ld_classic -arch armv7 -arch armv7s -miphoneos-version-min=6.0 -fno-objc-arc \
  "$ROOT_DIR/Legacy/Shared/AQLegacyCore.m" "$ROOT_DIR/Legacy/iOS6/AQiOS6App.m" \
  -framework Foundation -framework UIKit -framework CoreGraphics -framework QuartzCore \
  -framework AVFoundation -framework AudioToolbox -framework CoreLocation \
  -Werror=unguarded-availability -Os \
  -o "$IOS6_STAGE/AlQuran" 2>"$STAGE_ROOT/ios6_compile.log"; then
  echo "Compiled fresh 32-bit/64-bit iOS 8 & iOS 6 Mach-O binaries from source."
  "$STRIP_BIN" -x "$IOS8_STAGE/AlQuran" || true
  "$STRIP_BIN" -x "$IOS6_STAGE/AlQuran" || true
  cp "$IOS8_STAGE/AlQuran" "$PREBUILT_DIR/AlQuran-ios8.bin"
  cp "$IOS6_STAGE/AlQuran" "$PREBUILT_DIR/AlQuran-ios6.bin"
  shasum -a 256 "${SRC_FILES[@]}" > "$PREBUILT_DIR/sources.sha256"
elif [ -f "$PREBUILT_DIR/AlQuran-ios8.bin" ] && [ -f "$PREBUILT_DIR/AlQuran-ios6.bin" ] && [ -f "$PREBUILT_DIR/sources.sha256" ]; then
  echo "Active SDK lacks 32-bit armv7 linker slices (Xcode 26+); verifying SHA-256 against prebuilt Xcode 15 slices..."
  shasum -a 256 -c "$PREBUILT_DIR/sources.sha256"
  cp "$PREBUILT_DIR/AlQuran-ios8.bin" "$IOS8_STAGE/AlQuran"
  cp "$PREBUILT_DIR/AlQuran-ios6.bin" "$IOS6_STAGE/AlQuran"
  chmod +x "$IOS8_STAGE/AlQuran" "$IOS6_STAGE/AlQuran"
else
  echo "ERROR: Failed to compile legacy slices and no verified prebuilt slices exist:"
  cat "$STAGE_ROOT/ios8_compile.log" 2>/dev/null || true
  cat "$STAGE_ROOT/ios6_compile.log" 2>/dev/null || true
  exit 1
fi

# ==============================================================================
# 3. Package AlQuran-iOS8.ipa (iOS 8.0+ · Universal armv7 + armv7s + arm64)
# ==============================================================================
cp "$ROOT_DIR/Resources/Data/quran.json" "$IOS8_STAGE/quran.json"
cp "$ROOT_DIR/Resources/Fonts/AmiriQuran-Regular.ttf" "$IOS8_STAGE/AmiriQuran-Regular.ttf"
for F in Default.png Default@2x.png Default-568h@2x.png Default-667h@2x.png Default-736h@3x.png Default-Portrait~ipad.png; do
  cp "$STAGE_ROOT/assets/ios8_$F" "$IOS8_STAGE/$F"
done
populate_icons "$IOS8_STAGE"
printf "APPL????" > "$IOS8_STAGE/PkgInfo"

cat > "$IOS8_STAGE/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleDevelopmentRegion</key>
	<string>en</string>
	<key>CFBundleDisplayName</key>
	<string>Al-Qur'an</string>
	<key>CFBundleExecutable</key>
	<string>AlQuran</string>
	<key>CFBundleIconFiles</key>
	<array>
		<string>Icon.png</string>
		<string>Icon@2x.png</string>
		<string>Icon-60@2x.png</string>
		<string>Icon-60@3x.png</string>
		<string>Icon-72.png</string>
		<string>Icon-72@2x.png</string>
		<string>Icon-76.png</string>
		<string>Icon-76@2x.png</string>
	</array>
	<key>CFBundleIdentifier</key>
	<string>com.ivanaffriandi.alquran.ios8</string>
	<key>CFBundleInfoDictionaryVersion</key>
	<string>6.0</string>
	<key>CFBundleName</key>
	<string>AlQuran</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>${VER}</string>
	<key>CFBundleSignature</key>
	<string>????</string>
	<key>CFBundleSupportedPlatforms</key>
	<array>
		<string>iPhoneOS</string>
	</array>
	<key>CFBundleVersion</key>
	<string>${BUILD_NUM}</string>
	<key>LSRequiresIPhoneOS</key>
	<true/>
	<key>MinimumOSVersion</key>
	<string>8.0</string>
	<key>NSAppTransportSecurity</key>
	<dict>
		<key>NSAllowsArbitraryLoads</key>
		<true/>
	</dict>
	<key>NSLocationWhenInUseUsageDescription</key>
	<string>Allow Al-Qur'an to determine accurate Qibla direction and local prayer times.</string>
	<key>UIAppFonts</key>
	<array>
		<string>AmiriQuran-Regular.ttf</string>
	</array>
	<key>UIBackgroundModes</key>
	<array>
		<string>audio</string>
	</array>
	<key>UIDeviceFamily</key>
	<array>
		<integer>1</integer>
		<integer>2</integer>
	</array>
	<key>UILaunchImages</key>
	<array>
		<dict>
			<key>UILaunchImageMinimumOSVersion</key>
			<string>8.0</string>
			<key>UILaunchImageName</key>
			<string>Default-568h</string>
			<key>UILaunchImageOrientation</key>
			<string>Portrait</string>
			<key>UILaunchImageSize</key>
			<string>{320, 568}</string>
		</dict>
		<dict>
			<key>UILaunchImageMinimumOSVersion</key>
			<string>8.0</string>
			<key>UILaunchImageName</key>
			<string>Default-667h</string>
			<key>UILaunchImageOrientation</key>
			<string>Portrait</string>
			<key>UILaunchImageSize</key>
			<string>{375, 667}</string>
		</dict>
		<dict>
			<key>UILaunchImageMinimumOSVersion</key>
			<string>8.0</string>
			<key>UILaunchImageName</key>
			<string>Default-736h</string>
			<key>UILaunchImageOrientation</key>
			<string>Portrait</string>
			<key>UILaunchImageSize</key>
			<string>{414, 736}</string>
		</dict>
	</array>
	<key>UIRequiredDeviceCapabilities</key>
	<array>
		<string>armv7</string>
	</array>
	<key>UISupportedInterfaceOrientations</key>
	<array>
		<string>UIInterfaceOrientationPortrait</string>
	</array>
	<key>UISupportedInterfaceOrientations~ipad</key>
	<array>
		<string>UIInterfaceOrientationPortrait</string>
		<string>UIInterfaceOrientationLandscapeLeft</string>
		<string>UIInterfaceOrientationLandscapeRight</string>
	</array>
</dict>
</plist>
EOF
plutil -convert binary1 "$IOS8_STAGE/Info.plist"
codesign --force --sign - --digest-algorithm=sha1,sha256 "$IOS8_STAGE"
(
  cd "$STAGE_ROOT/ipa-ios8"
  zip -qry "$OUT_DIR/AlQuran-iOS8.ipa" Payload
)

# ==============================================================================
# 4. Package AlQuran-iOS6.ipa (iOS 6.0+ · 32-bit armv7 + armv7s Skeuomorphic Edition)
# ==============================================================================
cp "$ROOT_DIR/Resources/Data/quran.json" "$IOS6_STAGE/quran.json"
cp "$ROOT_DIR/Resources/Fonts/AmiriQuran-Regular.ttf" "$IOS6_STAGE/AmiriQuran-Regular.ttf"
for F in Default.png Default@2x.png Default-568h@2x.png Default-Portrait~ipad.png; do
  cp "$STAGE_ROOT/assets/ios6_$F" "$IOS6_STAGE/$F"
done
populate_icons "$IOS6_STAGE"
printf "APPL????" > "$IOS6_STAGE/PkgInfo"

cat > "$IOS6_STAGE/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleDevelopmentRegion</key>
	<string>en</string>
	<key>CFBundleDisplayName</key>
	<string>Al-Qur'an</string>
	<key>CFBundleExecutable</key>
	<string>AlQuran</string>
	<key>CFBundleIconFiles</key>
	<array>
		<string>Icon.png</string>
		<string>Icon@2x.png</string>
		<string>Icon-72.png</string>
		<string>Icon-72@2x.png</string>
	</array>
	<key>CFBundleIdentifier</key>
	<string>com.ivanaffriandi.alquran.ios6</string>
	<key>CFBundleInfoDictionaryVersion</key>
	<string>6.0</string>
	<key>CFBundleName</key>
	<string>AlQuran</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>${VER}</string>
	<key>CFBundleSignature</key>
	<string>????</string>
	<key>CFBundleSupportedPlatforms</key>
	<array>
		<string>iPhoneOS</string>
	</array>
	<key>CFBundleVersion</key>
	<string>${BUILD_NUM}</string>
	<key>LSRequiresIPhoneOS</key>
	<true/>
	<key>MinimumOSVersion</key>
	<string>6.0</string>
	<key>UIPrerenderedIcon</key>
	<true/>
	<key>UIAppFonts</key>
	<array>
		<string>AmiriQuran-Regular.ttf</string>
	</array>
	<key>UIBackgroundModes</key>
	<array>
		<string>audio</string>
	</array>
	<key>UIDeviceFamily</key>
	<array>
		<integer>1</integer>
		<integer>2</integer>
	</array>
	<key>UIRequiredDeviceCapabilities</key>
	<array>
		<string>armv7</string>
	</array>
	<key>UISupportedInterfaceOrientations</key>
	<array>
		<string>UIInterfaceOrientationPortrait</string>
	</array>
	<key>UISupportedInterfaceOrientations~ipad</key>
	<array>
		<string>UIInterfaceOrientationPortrait</string>
		<string>UIInterfaceOrientationLandscapeLeft</string>
		<string>UIInterfaceOrientationLandscapeRight</string>
	</array>
</dict>
</plist>
EOF
plutil -convert binary1 "$IOS6_STAGE/Info.plist"
codesign --force --sign - --digest-algorithm=sha1,sha256 "$IOS6_STAGE"
(
  cd "$STAGE_ROOT/ipa-ios6"
  zip -qry "$OUT_DIR/AlQuran-iOS6.ipa" Payload
)

echo "=== Verifying Compiled Legacy IPAs ==="
ls -lh "$OUT_DIR/AlQuran-iOS8.ipa" "$OUT_DIR/AlQuran-iOS6.ipa" "$PREBUILT_DIR"
file "$IOS8_STAGE/AlQuran"
file "$IOS6_STAGE/AlQuran"
codesign -dvvv "$IOS8_STAGE" 2>&1 | grep -E "Identifier|CodeDirectory|Hash"
codesign -dvvv "$IOS6_STAGE" 2>&1 | grep -E "Identifier|CodeDirectory|Hash"
