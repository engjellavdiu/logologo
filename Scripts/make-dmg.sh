#!/bin/zsh
# Builds the drag-to-install disk image: dist/Logologo-<version>.dmg
# Contains Logologo.app, an Applications shortcut, and a short read-me.
set -euo pipefail
cd "$(dirname "$0")/.."

./build.sh --no-install
VERSION=$(plutil -extract CFBundleShortVersionString raw Logologo.app/Contents/Info.plist)

STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
ditto Logologo.app "$STAGE/Logologo.app"
ln -s /Applications "$STAGE/Applications"
cat > "$STAGE/Read Me First.txt" <<'TXT'
Install Logologo
================
1. Drag Logologo onto the Applications folder.
2. Open Logologo from Applications or Launchpad.

If macOS says it "can't be opened" or "Apple could not verify" it:
Logologo is free and not notarized by Apple. To allow it once:
  • Open System Settings → Privacy & Security, scroll down and click
    "Open Anyway" next to the Logologo message, then confirm.
  • Or, in Terminal:  xattr -dr com.apple.quarantine /Applications/Logologo.app

Logologo never changes your original images — it always saves copies.
Made by Engjell Avdiu · engjellavdiu01@gmail.com
https://github.com/engjellavdiu/logologo
TXT

mkdir -p dist
DMG="dist/Logologo-$VERSION.dmg"
rm -f "$DMG"
hdiutil create -volname "Logologo $VERSION" -srcfolder "$STAGE" -fs HFS+ -format UDZO -imagekey zlib-level=9 -ov "$DMG" >/dev/null
# Do NOT codesign the DMG without a Developer ID + notarization: Gatekeeper refuses to
# open a downloaded DMG with an ad-hoc signature, whereas an unsigned DMG mounts normally.
hdiutil verify "$DMG" >/dev/null
echo "Built $(pwd)/$DMG ($(du -h "$DMG" | cut -f1 | tr -d ' '))"
