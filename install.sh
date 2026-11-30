#!/bin/bash
# Installs the latest Logologo release into /Applications.
#   curl -fsSL https://raw.githubusercontent.com/engjellavdiu/logologo/main/install.sh | bash
set -euo pipefail

REPO="engjellavdiu/logologo"
APP="/Applications/Logologo.app"

say() { printf '\033[1m%s\033[0m\n' "$*"; }
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }

[[ "$(uname -s)" == "Darwin" ]] || die "Logologo is a macOS app."
[[ "$(uname -m)" == "arm64" ]] || die "Logologo currently needs an Apple Silicon (M-series) Mac."
major=$(sw_vers -productVersion | cut -d. -f1)
(( major >= 14 )) || die "Logologo needs macOS 14 Sonoma or later (you have $(sw_vers -productVersion))."

say "Finding the latest Logologo release…"
url=$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" \
    | grep -o '"browser_download_url": *"[^"]*\.dmg"' | head -1 | sed 's/.*"\(https[^"]*\)"/\1/')
[[ -n "$url" ]] || die "Could not find a .dmg in the latest release of $REPO."

tmp=$(mktemp -d)
mnt=""
cleanup() { [[ -n "$mnt" ]] && hdiutil detach "$mnt" -quiet -force 2>/dev/null; rm -rf "$tmp"; }
trap cleanup EXIT

say "Downloading $(basename "$url")…"
curl -fL --progress-bar -o "$tmp/Logologo.dmg" "$url"

mnt=$(hdiutil attach -readonly -nobrowse -noautoopen "$tmp/Logologo.dmg" | awk -F'\t' '/\/Volumes\//{print $NF}')
[[ -d "$mnt/Logologo.app" ]] || die "The downloaded disk image does not contain Logologo.app."

if pgrep -xq Logologo; then
    say "Quitting the running Logologo…"
    osascript -e 'tell application id "com.engjell.logologo" to quit' >/dev/null 2>&1 || true
    sleep 1
fi

say "Installing to ${APP}…"
rm -rf "$APP"
ditto "$mnt/Logologo.app" "$APP"

version=$(defaults read "$APP/Contents/Info" CFBundleShortVersionString 2>/dev/null || echo "?")
say "✅ Logologo $version installed. Open it from Applications or Launchpad."
