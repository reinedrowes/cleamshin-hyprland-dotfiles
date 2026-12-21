#!/usr/bin/env bash
# Rofi utilities hub (SUPER+SHIFT+U).
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"
S="$BASE/hypr/scripts"

entries=(
    "Emoji picker"
    "Calculator"
    "Password"
    "Random wallpaper"
    "Toggle layout"
    "Screenshot region"
    "Clipboard history"
    "Keybinds"
)

choice=$(printf '%s\n' "${entries[@]}" | rofi -dmenu -i \
    -config "$BASE/rofi/config.rasi" \
    -theme "$BASE/rofi/themes/menu.rasi" \
    -p "Utilities")

[ -n "$choice" ] || exit 0

case "$choice" in
    "Emoji picker")        exec "$S/emoji.sh" ;;
    "Calculator")          exec "$S/calc.sh" ;;
    "Password")            exec "$S/password.sh" ;;
    "Random wallpaper")    exec "$S/random-wallpaper.sh" ;;
    "Toggle layout")       exec "$S/layout.sh" toggle ;;
    "Screenshot region")   exec "$S/screenshot.sh" region ;;
    "Clipboard history")   exec "$BASE/rofi/clipboard.sh" ;;
    "Keybinds")            exec "$S/keys-menu.sh" ;;
esac
