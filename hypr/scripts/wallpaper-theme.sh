#!/usr/bin/env bash
# Builds a theme from the current wallpaper using matugen,
# then applies it as the "custom" theme.
# Usage: wallpaper-theme.sh [--no-apply]
set -u

BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"
apply=1
[ "${1:-}" = "--no-apply" ] && apply=0

current=$(tr -d '[:space:]' < "$BASE/current_theme" 2>/dev/null)
current=${current:-aurora}

wall=$(tr -d '\n' < "$BASE/current_wallpaper" 2>/dev/null)
if [ -z "$wall" ]; then
    wall=$(sed -n 's/^[[:space:]]*wallpaper[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$BASE/hypr/themes/$current.lua" 2>/dev/null | head -1)
fi
[ -n "$wall" ] || wall="aurora.jpg"
case "$wall" in
    /*) ;;
    *) wall="$BASE/wallpapers/$wall" ;;
esac

[ -f "$wall" ] || { echo "wallpaper not found: $wall" >&2; exit 1; }
command -v matugen >/dev/null 2>&1 || { echo "matugen is required" >&2; exit 1; }
command -v python3 >/dev/null 2>&1 || { echo "python3 is required" >&2; exit 1; }

json=$(mktemp)
if ! matugen image "$wall" --prefer saturation -m dark -j hex --dry-run 2>/dev/null > "$json"; then
    rm -f "$json"
    echo "matugen failed" >&2
    exit 1
fi

python3 - "$json" "$BASE/hypr/themes/custom.lua" "$(basename "$wall")" <<'PYEOF'
import json
import sys

src, dst, wall = sys.argv[1], sys.argv[2], sys.argv[3]
data = json.load(open(src))
colors = data.get("colors", {})


def pick(name, fallback):
    entry = colors.get(name)
    if entry and "dark" in entry:
        return entry["dark"]["color"]
    return fallback


bg = pick("background", "#111318")
bg_alt = pick("surface_container", "#1a1c22")
fg = pick("on_background", "#e3e4ea")
muted = pick("outline", "#8d9199")
accent = pick("primary", "#a1cafd")
accent2 = pick("tertiary", "#d7bee4")
on_accent = pick("on_primary", "#003259")
danger = pick("error", "#ffb4ab")

content = f'''-- Cleamshin theme: Wallpaper
-- Generated from {wall} by wallpaper-theme.sh (matugen).
return {{
    name = "Wallpaper",
    wallpaper = "{wall}",

    bg = "{bg}",
    bgAlt = "{bg_alt}",
    fg = "{fg}",
    muted = "{muted}",
    accent = "{accent}",
    accent2 = "{accent2}",
    accentText = "{on_accent}",
    danger = "{danger}",
}}
'''
open(dst, "w").write(content)
print(dst)
PYEOF

rm -f "$json"

if [ "$apply" = "1" ]; then
    exec "$BASE/hypr/scripts/theme-set.sh" custom
fi
