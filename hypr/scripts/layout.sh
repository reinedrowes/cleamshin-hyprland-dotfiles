#!/usr/bin/env bash
# Toggles the tiling layout between dwindle and master.
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"

current=$(tr -d '[:space:]' < "$BASE/layout_mode" 2>/dev/null)
current=${current:-dwindle}

case "${1:-toggle}" in
    dwindle|master) next="$1" ;;
    toggle) if [ "$current" = "dwindle" ]; then next=master; else next=dwindle; fi ;;
    *) echo "usage: $0 [dwindle|master|toggle]" >&2; exit 1 ;;
esac

printf '%s\n' "$next" > "$BASE/layout_mode"

if command -v hyprctl >/dev/null 2>&1 && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    hyprctl eval "hl.config({ general = { layout = \"$next\" } })" >/dev/null 2>&1 || true
fi

notify-send -a Cleamshin "Layout" "$next" 2>/dev/null || true
