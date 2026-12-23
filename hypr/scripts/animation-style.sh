#!/usr/bin/env bash
# Switches the Hyprland window animation style between slide and popin.
# Usage: animation-style.sh [slide|popin|toggle]
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"
STATE="$BASE/animation_style"

current=""
if [ -f "$STATE" ]; then
    current=$(tr -d '[:space:]' < "$STATE")
fi
current=${current:-slide}

case "${1:-toggle}" in
    slide|popin) next="$1" ;;
    toggle) if [ "$current" = "popin" ]; then next=slide; else next=popin; fi ;;
    *)
        echo "usage: $0 [slide|popin|toggle]" >&2
        exit 1
        ;;
esac

printf '%s\n' "$next" > "$STATE"

if command -v hyprctl >/dev/null 2>&1 && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    hyprctl reload >/dev/null 2>&1 || true
fi

if command -v notify-send >/dev/null 2>&1; then
    notify-send -a Cleamshin -t 2000 "Window animations" "$next" 2>/dev/null || true
fi

echo "$next"
