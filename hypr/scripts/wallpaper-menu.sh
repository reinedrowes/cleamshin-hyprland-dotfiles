#!/usr/bin/env bash
# Rofi wallpaper picker (SUPER+W).
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"

mapfile -t files < <(
    find "$BASE/wallpapers" "$HOME/Downloads/wall" "$HOME/Pictures/Wallpapers" "$HOME/Pictures" \
        -maxdepth 1 -type f \
        \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
        2>/dev/null | sort -u
)

[ "${#files[@]}" -gt 0 ] || exit 0

choice=$(
    for f in "${files[@]}"; do
        printf '%s\0icon\x1f%s\n' "$(basename "$f")" "$f"
    done | rofi -dmenu -i -show-icons \
        -config "$BASE/rofi/config.rasi" \
        -theme "$BASE/rofi/themes/wallpaper.rasi" \
        -p "Wallpaper"
)

[ -n "$choice" ] || exit 0

for f in "${files[@]}"; do
    if [ "$(basename "$f")" = "$choice" ]; then
        printf '%s\n' "$f" > "$BASE/current_wallpaper"
        exec "$BASE/hypr/scripts/wallpaper.sh" "$f"
    fi
done
