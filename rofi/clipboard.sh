#!/usr/bin/env bash
# Clipboard history picker.
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"

command -v cliphist >/dev/null 2>&1 || exit 0

sel=$(cliphist list | rofi -dmenu -display-columns 2 \
    -config "$BASE/rofi/config.rasi" \
    -theme "$BASE/rofi/themes/menu.rasi" \
    -p "Clipboard")

[ -n "$sel" ] || exit 0
printf '%s\n' "$sel" | cliphist decode | wl-copy
