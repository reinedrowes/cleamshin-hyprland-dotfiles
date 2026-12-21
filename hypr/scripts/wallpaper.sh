#!/usr/bin/env bash
# Applies a wallpaper:
#   wallpaper.sh [path]   - explicit image
#   wallpaper.sh          - current_wallpaper override, else the active theme's wallpaper
# Works with hyprpaper, swww or swaybg; the Quickshell island draws it itself
# via current_wallpaper / the theme.
set -u

BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"

WALL="${1:-}"
if [ -z "$WALL" ] && [ -s "$BASE/current_wallpaper" ]; then
    WALL=$(tr -d '\n' < "$BASE/current_wallpaper")
fi

if [ -z "$WALL" ]; then
    THEME=$(tr -d '[:space:]' < "$BASE/current_theme" 2>/dev/null || true)
    THEME=${THEME:-aurora}
    CONF="$BASE/hypr/themes/$THEME.lua"
    if [ -f "$CONF" ]; then
        WALL=$(sed -n 's/^[[:space:]]*wallpaper[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$CONF" | head -1)
    fi
    [ -n "$WALL" ] || WALL="$THEME.jpg"
fi

case "$WALL" in
    /*) ;;
    *) WALL="$BASE/wallpapers/$WALL" ;;
esac
[ -f "$WALL" ] || exit 0

if command -v awww >/dev/null 2>&1; then
    if ! pgrep -x awww-daemon >/dev/null; then
        awww-daemon >/dev/null 2>&1 &
        sleep 0.4
    fi
    awww img "$WALL" \
        --transition-type center \
        --transition-duration 1.6 \
        --transition-fps 60 >/dev/null 2>&1
elif command -v hyprctl >/dev/null 2>&1 && command -v hyprpaper >/dev/null 2>&1; then
    if ! pgrep -x hyprpaper >/dev/null; then
        hyprpaper >/dev/null 2>&1 &
        sleep 0.4
    fi
    hyprctl hyprpaper unload all >/dev/null 2>&1
    hyprctl hyprpaper preload "$WALL" >/dev/null 2>&1
    hyprctl hyprpaper wallpaper ",$WALL" >/dev/null 2>&1
elif command -v swww >/dev/null 2>&1; then
    if ! pgrep -x swww-daemon >/dev/null; then
        swww-daemon >/dev/null 2>&1 &
        sleep 0.3
    fi
    swww img "$WALL" --transition-type grow --transition-duration 0.6 >/dev/null 2>&1
elif command -v swaybg >/dev/null 2>&1; then
    pkill -x swaybg 2>/dev/null
    swaybg -i "$WALL" -m fill >/dev/null 2>&1 &
fi
