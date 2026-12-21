#!/usr/bin/env bash
# Picks a random wallpaper from the collection and applies it.
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"

mapfile -t walls < <(find "$BASE/wallpapers" -maxdepth 1 -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) | sort)

[ "${#walls[@]}" -gt 0 ] || exit 0
pick="${walls[RANDOM % ${#walls[@]}]}"
printf '%s\n' "$pick" > "$BASE/current_wallpaper"
exec "$BASE/hypr/scripts/wallpaper.sh" "$pick"
