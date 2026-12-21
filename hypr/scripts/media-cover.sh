#!/usr/bin/env bash
# Fetches the current player's cover art for hyprlock.
OUT="/tmp/cleamshin-cover.png"
STAMP="/tmp/cleamshin-cover.url"
BLANK="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)/assets/blank.png"

url=$(playerctl metadata mpris:artUrl 2>/dev/null)

if [ -z "$url" ]; then
    # Nothing playing: hide the cover with a transparent image.
    if [ "$(cat "$STAMP" 2>/dev/null)" != "none" ]; then
        cp "$BLANK" "$OUT"
        printf 'none' > "$STAMP"
    fi
    exit 0
fi

[ "$(cat "$STAMP" 2>/dev/null)" = "$url" ] && exit 0

case "$url" in
    file://*) src="${url#file://}" ;;
    http*)
        curl -s --max-time 6 "$url" -o /tmp/cleamshin-cover.dl && src=/tmp/cleamshin-cover.dl
        ;;
    *) src="$url" ;;
esac

[ -n "${src:-}" ] && [ -f "$src" ] || exit 0

cp "$src" "$OUT"
printf '%s' "$url" > "$STAMP"
