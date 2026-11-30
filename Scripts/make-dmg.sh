#!/bin/zsh
# Builds the drag-to-install disk image: dist/Logologo-<version>.dmg
# A styled window (background with arrow + first-launch help) with Logologo.app
# and an Applications shortcut. Uses only built-in tools: hdiutil + Finder via
# AppleScript (macOS may ask once to allow your terminal to control Finder).
set -euo pipefail
cd "$(dirname "$0")/.."

./build.sh --no-install
VERSION=$(plutil -extract CFBundleShortVersionString raw Logologo.app/Contents/Info.plist)
VOL="Logologo $VERSION"
DMG="dist/Logologo-$VERSION.dmg"

WORK=$(mktemp -d)
MNT=""
cleanup() {
    [[ -n "$MNT" && -d "$MNT" ]] && hdiutil detach "$MNT" -force -quiet || true
    rm -rf "$WORK"
}
trap cleanup EXIT

STAGE="$WORK/stage"
mkdir -p "$STAGE/.background"
ditto Logologo.app "$STAGE/Logologo.app"
ln -s /Applications "$STAGE/Applications"
swift Scripts/make-dmg-background.swift "$WORK/bg" >/dev/null
tiffutil -cathidpicheck "$WORK/bg/background.png" "$WORK/bg/background@2x.png" \
    -out "$STAGE/.background/background.tiff" 2>/dev/null

# An already-mounted volume with the same name would make Finder style the wrong window.
[[ -d "/Volumes/$VOL" ]] && hdiutil detach "/Volumes/$VOL" -force -quiet

hdiutil create -volname "$VOL" -srcfolder "$STAGE" -fs HFS+ -format UDRW -ov "$WORK/rw.dmg" >/dev/null
MNT=$(hdiutil attach -readwrite -noverify -noautoopen -nobrowse "$WORK/rw.dmg" | awk -F'\t' '/\/Volumes\//{print $NF}')
[[ "$MNT" == "/Volumes/$VOL" ]] || { echo "Unexpected mount point: $MNT" >&2; exit 1; }

# Window: 640×400 content. Icon positions must match Scripts/make-dmg-background.swift.
osascript <<OSA
tell application "Finder"
    tell disk "$VOL"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set pathbar visible of container window to false
        set the bounds of container window to {200, 120, 840, 548}
        set opts to the icon view options of container window
        set arrangement of opts to not arranged
        set icon size of opts to 112
        set text size of opts to 13
        set label position of opts to bottom
        set shows item info of opts to false
        set shows icon preview of opts to false
        set background picture of opts to file ".background:background.tiff"
        set position of item "Logologo.app" of container window to {170, 185}
        set position of item "Applications" of container window to {470, 185}
        update without registering applications
        delay 1
        close
    end tell
end tell
OSA

# Finder writes .DS_Store asynchronously; wait for it before detaching.
for _ in {1..20}; do [[ -f "$MNT/.DS_Store" ]] && break; sleep 0.5; done
[[ -f "$MNT/.DS_Store" ]] || { echo "Finder did not save the window layout (.DS_Store missing)." >&2; exit 1; }
rm -rf "$MNT/.fseventsd" "$MNT/.Trashes"
chmod -Rf go-w "$MNT" || true
sync
hdiutil detach "$MNT" -quiet
MNT=""

mkdir -p dist
rm -f "$DMG"
hdiutil convert "$WORK/rw.dmg" -format UDZO -imagekey zlib-level=9 -o "$DMG" >/dev/null
# Do NOT codesign the DMG without a Developer ID + notarization: Gatekeeper refuses to
# open a downloaded DMG with an ad-hoc signature, whereas an unsigned DMG mounts normally.
hdiutil verify "$DMG" >/dev/null
echo "Built $(pwd)/$DMG ($(du -h "$DMG" | cut -f1 | tr -d ' '))"
