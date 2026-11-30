#!/bin/zsh
# Builds Logologo.app from the SwiftPM package (no Xcode required) and installs it
# to /Applications. Pass --no-install to only build ./Logologo.app.
set -euo pipefail
cd "$(dirname "$0")"

VERSION="1.0"
BUILD="1"

INSTALL=1
for arg in "$@"; do
    case "$arg" in
        --no-install) INSTALL=0 ;;
        *) echo "Unknown option: $arg (usage: ./build.sh [--no-install])" >&2; exit 2 ;;
    esac
done

swift build -c release
BIN="$(swift build -c release --show-bin-path)/Logologo"

APP="Logologo.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Logologo"

[[ -f Resources/AppIcon.icns ]] || swift Scripts/make-icon.swift
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Logologo</string>
    <key>CFBundleDisplayName</key><string>Logologo</string>
    <key>CFBundleIdentifier</key><string>com.engjell.logologo</string>
    <key>CFBundleExecutable</key><string>Logologo</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleShortVersionString</key><string>VERSION_PLACEHOLDER</string>
    <key>CFBundleVersion</key><string>BUILD_PLACEHOLDER</string>
    <key>NSHumanReadableCopyright</key><string>© 2026 Engjell Avdiu</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST
sed -i '' -e "s/VERSION_PLACEHOLDER/$VERSION/" -e "s/BUILD_PLACEHOLDER/$BUILD/" "$APP/Contents/Info.plist"

codesign --force -s - "$APP"
echo "Built $(pwd)/$APP"

[[ "$INSTALL" == 1 ]] || exit 0

DEST="/Applications/$APP"
if pgrep -f "$DEST/Contents/MacOS/Logologo" >/dev/null; then
    echo "Quitting running Logologo…"
    osascript -e 'tell application id "com.engjell.logologo" to quit' >/dev/null 2>&1 || true
    for _ in {1..20}; do pgrep -f "$DEST/Contents/MacOS/Logologo" >/dev/null || break; sleep 0.25; done
fi
rm -rf "$DEST"
ditto "$APP" "$DEST"
touch "$DEST"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$DEST"
echo "Installed $DEST"
