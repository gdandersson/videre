#!/bin/sh
# Build a signed Mac App Store upload package. Does not upload or submit it.
set -eu

ROOT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
: "${CODE_SIGN_IDENTITY:?Set CODE_SIGN_IDENTITY to your Apple Distribution identity}"
: "${INSTALLER_SIGN_IDENTITY:?Set INSTALLER_SIGN_IDENTITY to your Mac App Store installer identity}"
: "${PROVISIONING_PROFILE_PATH:?Set PROVISIONING_PROFILE_PATH to your Mac App Store distribution profile}"

if [ "$CODE_SIGN_IDENTITY" = "-" ]; then
    echo "Mac App Store packaging requires a distribution signing identity." >&2
    exit 1
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT HUP INT TERM
security cms -D -i "$PROVISIONING_PROFILE_PATH" > "$WORK_DIR/profile.plist"
PLIST_BUDDY=/usr/libexec/PlistBuddy
APP_IDENTIFIER="$($PLIST_BUDDY -c 'Print :Entitlements:com.apple.application-identifier' "$WORK_DIR/profile.plist")"
TEAM_IDENTIFIER="$($PLIST_BUDDY -c 'Print :Entitlements:com.apple.developer.team-identifier' "$WORK_DIR/profile.plist")"
BUNDLE_IDENTIFIER="$($PLIST_BUDDY -c 'Print :CFBundleIdentifier' "$ROOT_DIR/macOS/Info.plist")"

# Require an explicit App ID; reject development and device-limited profiles.
case "$APP_IDENTIFIER" in
    *.*) PROFILE_BUNDLE_IDENTIFIER="${APP_IDENTIFIER#*.}" ;;
    *) echo "Invalid application identifier in provisioning profile." >&2; exit 1 ;;
esac
if [ "$PROFILE_BUNDLE_IDENTIFIER" != "$BUNDLE_IDENTIFIER" ]; then
    echo "Profile App ID must match $BUNDLE_IDENTIFIER exactly." >&2
    exit 1
fi
DEBUG_ALLOWED="$($PLIST_BUDDY -c 'Print :Entitlements:com.apple.security.get-task-allow' "$WORK_DIR/profile.plist" 2>/dev/null || true)"
ALL_DEVICES="$($PLIST_BUDDY -c 'Print :ProvisionsAllDevices' "$WORK_DIR/profile.plist" 2>/dev/null || true)"
PROFILE_PLATFORM="$($PLIST_BUDDY -c 'Print :Platform:0' "$WORK_DIR/profile.plist")"
if [ "$PROFILE_PLATFORM" != "OSX" ]; then
    echo "Use a macOS provisioning profile." >&2
    exit 1
fi
if [ "$DEBUG_ALLOWED" = "true" ] || \
   "$PLIST_BUDDY" -c 'Print :ProvisionedDevices' "$WORK_DIR/profile.plist" >/dev/null 2>&1 || \
   [ "$ALL_DEVICES" = "true" ]; then
    echo "Use a Mac App Store distribution profile, not a development or Developer ID profile." >&2
    exit 1
fi

cp "$ROOT_DIR/macOS/Videre.entitlements" "$WORK_DIR/Videre.entitlements"
"$PLIST_BUDDY" -c "Add :com.apple.application-identifier string $APP_IDENTIFIER" "$WORK_DIR/Videre.entitlements"
"$PLIST_BUDDY" -c "Add :com.apple.developer.team-identifier string $TEAM_IDENTIFIER" "$WORK_DIR/Videre.entitlements"
export CODE_SIGN_IDENTITY PROVISIONING_PROFILE_PATH
ENTITLEMENTS_PATH="$WORK_DIR/Videre.entitlements" sh "$ROOT_DIR/scripts/build-app.sh" release

SIGNATURE_INFO="$(codesign --display --verbose=4 "$ROOT_DIR/.build/Videre.app" 2>&1)"
case "$SIGNATURE_INFO" in
    *'Authority=Apple Distribution:'*|*'Authority=3rd Party Mac Developer Application:'*) ;;
    *) echo "The app must be signed with a Mac App Store distribution certificate." >&2; exit 1 ;;
esac
SIGNED_TEAM="$(printf '%s\n' "$SIGNATURE_INFO" | sed -n 's/^TeamIdentifier=//p')"
if [ "$SIGNED_TEAM" != "$TEAM_IDENTIFIER" ]; then
    echo "The signing certificate and provisioning profile must belong to the same team." >&2
    exit 1
fi

PKG_PATH="$ROOT_DIR/.build/Videre-MacAppStore.pkg"
productbuild --component "$ROOT_DIR/.build/Videre.app" /Applications \
    --sign "$INSTALLER_SIGN_IDENTITY" "$PKG_PATH"
pkgutil --check-signature "$PKG_PATH"
PACKAGE_SIGNATURE="$(pkgutil --check-signature "$PKG_PATH")"
case "$PACKAGE_SIGNATURE" in
    *'3rd Party Mac Developer Installer:'*) ;;
    *) echo "The package must be signed with a Mac App Store installer certificate." >&2; exit 1 ;;
esac
echo "Upload with Transporter: $PKG_PATH"
