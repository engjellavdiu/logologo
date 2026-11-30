#!/bin/zsh
# Proves Logologo never modifies originals.
#   Scripts/testkit-check.sh before   # record checksums of TestKit originals
#   Scripts/testkit-check.sh after    # compare, and list what Logologo produced
set -euo pipefail
cd "$(dirname "$0")/.."
KIT="TestKit"
SNAP="$KIT/.originals.sha"

originals() { find "$KIT/Photos" "$KIT/logo.png" -type f ! -path "*/logologo*" ! -name ".*" | sort; }

case "${1:-}" in
before)
    originals | while read -r f; do shasum -a 256 "$f"; done > "$SNAP"
    echo "Recorded $(wc -l < "$SNAP" | tr -d ' ') originals in $SNAP"
    ;;
after)
    [[ -f "$SNAP" ]] || { echo "Run '$0 before' first." >&2; exit 1; }
    if shasum -a 256 -c "$SNAP" --quiet; then
        echo "✅ All $(wc -l < "$SNAP" | tr -d ' ') originals are byte-for-byte unchanged."
    else
        echo "❌ Some originals changed (see above)."; exit 1
    fi
    echo
    for d in "$KIT"/Photos/logologo*(N/); do
        echo "📁 $d"
        for f in "$d"/*(N); do
            echo "   $(basename "$f")  —  $(sips -g pixelWidth -g pixelHeight "$f" | awk '/pixel/{printf "%s ", $2}' | sed 's/ $//;s/ / × /')"
        done
    done
    leftovers=$(find "$KIT/Photos" -name ".logologo-*" | wc -l | tr -d ' ')
    [[ "$leftovers" == 0 ]] && echo "✅ No temporary files left behind." || echo "❌ $leftovers temp files left behind."
    ;;
*)
    echo "usage: $0 before|after" >&2; exit 2 ;;
esac
