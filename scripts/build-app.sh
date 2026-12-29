#!/bin/sh
set -eu

ROOT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
CONFIGURATION="${1:-release}"
CODE_SIGN_IDENTITY="${CODE_SIGN_IDENTITY:--}"
ENTITLEMENTS_PATH="${ENTITLEMENTS_PATH:-$ROOT_DIR/macOS/Videre.entitlements}"

cd "$ROOT_DIR"
# Build each slice explicitly so SwiftPM versions use the same SDK/deployment
# settings, then combine them into one universal executable.
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"
SDK_VERSION="$(xcrun --sdk macosx --show-sdk-version)"
SDK_BUILD="$(xcrun --sdk macosx --show-sdk-build-version)"
for ARCH in arm64 x86_64; do
    swift build --build-system native -c "$CONFIGURATION" --product videre --arch "$ARCH" --sdk "$SDK_PATH"
done
ARM_BIN_DIR="$(swift build --build-system native -c "$CONFIGURATION" --arch arm64 --show-bin-path)"
INTEL_BIN_DIR="$(swift build --build-system native -c "$CONFIGURATION" --arch x86_64 --show-bin-path)"
APP_DIR="$ROOT_DIR/.build/Videre.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"

rm -rf "$APP_DIR"

RESOURCES_DIR="$CONTENTS_DIR/Resources"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$ROOT_DIR/macOS/Info.plist" "$CONTENTS_DIR/Info.plist"
cp "$ROOT_DIR/macOS/Videre.icns" "$RESOURCES_DIR/Videre.icns"
lipo -create "$ARM_BIN_DIR/videre" "$INTEL_BIN_DIR/videre" -output "$MACOS_DIR/videre"

# SwiftPM does not generate an app Info.plist; record the actual tools/SDK used.
XCODE_INFO="$(xcodebuild -version)"
XCODE_BUILD="$(printf '%s\n' "$XCODE_INFO" | awk '/^Build version / {print $3}')"
XCODE_VERSION="$(printf '%s\n' "$XCODE_INFO" | awk '/^Xcode / {split($2, v, "."); printf "%d%d%d", v[1], v[2], v[3]}')"
/usr/libexec/PlistBuddy -c "Add :DTPlatformName string macosx" "$CONTENTS_DIR/Info.plist"
/usr/libexec/PlistBuddy -c "Add :DTPlatformVersion string $SDK_VERSION" "$CONTENTS_DIR/Info.plist"
/usr/libexec/PlistBuddy -c "Add :DTSDKName string macosx$SDK_VERSION" "$CONTENTS_DIR/Info.plist"
/usr/libexec/PlistBuddy -c "Add :DTSDKBuild string $SDK_BUILD" "$CONTENTS_DIR/Info.plist"
/usr/libexec/PlistBuddy -c "Add :DTXcode string $XCODE_VERSION" "$CONTENTS_DIR/Info.plist"
/usr/libexec/PlistBuddy -c "Add :DTXcodeBuild string $XCODE_BUILD" "$CONTENTS_DIR/Info.plist"

if [ -n "${APP_VERSION:-}" ]; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $APP_VERSION" "$CONTENTS_DIR/Info.plist"
fi
if [ -n "${BUILD_NUMBER:-}" ]; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$CONTENTS_DIR/Info.plist"
fi
if [ -n "${PROVISIONING_PROFILE_PATH:-}" ]; then
    cp "$PROVISIONING_PROFILE_PATH" "$CONTENTS_DIR/embedded.provisionprofile"
fi

if [ "$CODE_SIGN_IDENTITY" = "-" ]; then
    codesign --force --sign - --entitlements "$ENTITLEMENTS_PATH" "$APP_DIR"
else
    codesign --force --sign "$CODE_SIGN_IDENTITY" --timestamp --options runtime \
        --entitlements "$ENTITLEMENTS_PATH" "$APP_DIR"
fi
codesign --verify --strict --verbose=2 "$APP_DIR"

echo "$APP_DIR"
