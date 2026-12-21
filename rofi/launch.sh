#!/usr/bin/env bash
# Toggles the rofi launcher (grid mode).
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"

if pgrep -x rofi >/dev/null; then
    pkill -x rofi
    exit 0
fi

exec rofi -show drun -config "$BASE/rofi/config.rasi" -theme "$BASE/rofi/themes/grid.rasi"
