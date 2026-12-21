#!/usr/bin/env bash
# Theme picker with wallpaper previews (hero select).
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"
THEMES_DIR="$BASE/hypr/themes"

names=()
paths=()

for f in "$THEMES_DIR"/*.lua; do
    [ -f "$f" ] || continue
    name=$(basename "$f" .lua)
    wall=$(sed -n 's/^[[:space:]]*wallpaper[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$f" | head -1)
    case "$wall" in
        "") path="$BASE/assets/logo.png" ;;
        /*) path="$wall" ;;
        *) path="$BASE/wallpapers/$wall" ;;
    esac
    [ -f "$path" ] || path="$BASE/assets/logo.png"
    names+=("$name")
    paths+=("$path")
done

[ "${#names[@]}" -gt 0 ] || exit 0

choice=$(
    for i in "${!names[@]}"; do
        printf '%s\0icon\x1f%s\n' "${names[$i]}" "${paths[$i]}"
    done | rofi -dmenu -i -show-icons \
        -config "$BASE/rofi/config.rasi" \
        -theme "$BASE/rofi/themes/hero.rasi" \
        -p "Theme"
)

[ -n "$choice" ] || exit 0
exec "$BASE/hypr/scripts/theme-set.sh" "$choice"
