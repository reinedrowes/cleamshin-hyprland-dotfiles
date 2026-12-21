#!/usr/bin/env bash
# Rofi "pins" mode: toggle dock pins. Used via -modi "pins:...".
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
PINS="$BASE/dock_pins"

list_apps() {
    local dirs="/usr/share/applications $HOME/.local/share/applications /var/lib/flatpak/exports/share/applications"
    local d f id star
    for d in $dirs; do
        [ -d "$d" ] || continue
        for f in "$d"/*.desktop; do
            [ -f "$f" ] || continue
            grep -q '^NoDisplay=true' "$f" 2>/dev/null && continue
            id=$(basename "$f" .desktop)
            if grep -qxF "$id" "$PINS" 2>/dev/null; then star="★"; else star="☆"; fi
            printf '%s  %s\n' "$star" "$id"
        done
    done | sort -u
}

if [ $# -gt 0 ]; then
    id="${1#*  }"
    touch "$PINS"
    if grep -qxF "$id" "$PINS"; then
        grep -vxF "$id" "$PINS" > "$PINS.tmp" && mv "$PINS.tmp" "$PINS"
    else
        printf '%s\n' "$id" >> "$PINS"
    fi
fi

list_apps
