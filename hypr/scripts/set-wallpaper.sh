#!/usr/bin/env bash
# Sets an explicit wallpaper (writes the override and applies it).
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"
path="${1:-}"

[ -n "$path" ] && [ -f "$path" ] || exit 1
printf '%s\n' "$path" > "$BASE/current_wallpaper"
exec "$BASE/hypr/scripts/wallpaper.sh" "$path"
