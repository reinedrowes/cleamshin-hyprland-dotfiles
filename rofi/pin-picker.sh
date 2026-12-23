#!/usr/bin/env bash
# Rofi app picker that pins the chosen app to the dock.
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
PINS="$BASE/dock_pins"

ids=()
names=()
icons=()

for d in /usr/share/applications "$HOME/.local/share/applications" /var/lib/flatpak/exports/share/applications; do
    [ -d "$d" ] || continue
    for f in "$d"/*.desktop; do
        [ -f "$f" ] || continue
        grep -q '^NoDisplay=true' "$f" 2>/dev/null && continue
        id=$(basename "$f" .desktop)
        name=$(sed -n 's/^Name=//p' "$f" | head -1)
        icon=$(sed -n 's/^Icon=//p' "$f" | head -1)
        [ -n "$name" ] || continue
        case " ${ids[*]} " in *" $id "*) continue ;; esac
        ids+=("$id")
        names+=("$name")
        icons+=("${icon:-application-x-executable}")
    done
done

[ "${#ids[@]}" -gt 0 ] || exit 0

# Write name\0icon\x1ficon directly to rofi; storing it in a shell variable
# would drop the NUL byte and the icons would never show up.
selection=$(
    for i in "${!names[@]}"; do
        printf '%s\0icon\x1f%s\n' "${names[$i]}" "${icons[$i]}"
    done | rofi -dmenu -i -show-icons -format i \
        -config "$BASE/rofi/config.rasi" \
        -theme "$BASE/rofi/themes/menu.rasi" \
        -p "Pin app"
)

[ -n "$selection" ] || exit 0
case "$selection" in *[!0-9]*) exit 0 ;; esac
id="${ids[$selection]}"
touch "$PINS"
grep -qxF "$id" "$PINS" || printf '%s\n' "$id" >> "$PINS"
