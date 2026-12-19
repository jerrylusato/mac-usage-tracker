#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
VERSION=$(plutil -extract version raw -o - version.json)
BUILD=$(plutil -extract build raw -o - version.json)
DMG=${1:-dist/mac-usage-$VERSION-universal.dmg}
MOUNT_DIR=$(mktemp -d "${TMPDIR:-/tmp}/mac-usage-mount.XXXXXX")
MOUNTED=0
cleanup() {
  if [ "$MOUNTED" = 1 ]; then hdiutil detach "$MOUNT_DIR" >/dev/null; fi
  rmdir "$MOUNT_DIR"
}
trap cleanup EXIT HUP INT TERM
hdiutil attach -readonly -nobrowse -mountpoint "$MOUNT_DIR" "$DMG" >/dev/null
MOUNTED=1
APP="$MOUNT_DIR/Mac Usage.app"
test -d "$APP"
test "$(readlink "$MOUNT_DIR/Applications")" = /Applications
cmp Artwork/Usage.icns "$MOUNT_DIR/.VolumeIcon.icns"
./scripts/installer.sh verify "$MOUNT_DIR"
codesign --verify --deep --strict "$APP"
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIconFile' "$APP/Contents/Info.plist")" = Usage.icns
cmp Artwork/Usage.icns "$APP/Contents/Resources/Usage.icns"
cmp Artwork/UsageTemplate.svg "$APP/Contents/Resources/UsageTemplate.svg"
lipo "$APP/Contents/Frameworks/Sparkle.framework/Sparkle" -verify_arch arm64
lipo "$APP/Contents/Frameworks/Sparkle.framework/Sparkle" -verify_arch x86_64
test "$(/usr/libexec/PlistBuddy -c 'Print :SURequireSignedFeed' "$APP/Contents/Info.plist")" = true
if [ -n "${SPARKLE_PUBLIC_KEY:-}" ]; then
  test "$(/usr/libexec/PlistBuddy -c 'Print :SUPublicEDKey' "$APP/Contents/Info.plist")" = "$SPARKLE_PUBLIC_KEY"
fi
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")" = "$VERSION"
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$APP/Contents/Info.plist")" = "$BUILD"
lipo "$APP/Contents/MacOS/MacUsageTracker" -verify_arch arm64
lipo "$APP/Contents/MacOS/MacUsageTracker" -verify_arch x86_64
printf 'Verified installer layout and version %s (%s)\n' "$VERSION" "$BUILD"
