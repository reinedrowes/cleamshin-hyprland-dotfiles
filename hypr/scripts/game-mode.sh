#!/usr/bin/env bash
# Game mode: disables all Hyprland animations (and blur) for maximum FPS.
# Usage: game-mode.sh [toggle|on|off|status]
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"

state=$(tr -d '[:space:]' < "$BASE/game_mode" 2>/dev/null)
state=${state:-0}

case "${1:-toggle}" in
    status)
        echo "$state"
        exit 0
        ;;
    on)     new=1 ;;
    off)    new=0 ;;
    toggle) if [ "$state" = "1" ]; then new=0; else new=1; fi ;;
    *)
        echo "usage: $0 [toggle|on|off|status]" >&2
        exit 1
        ;;
esac

printf '%s\n' "$new" > "$BASE/game_mode"

if command -v hyprctl >/dev/null 2>&1 && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    if [ "$new" = "1" ]; then
        hyprctl eval 'hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false } } })' >/dev/null 2>&1
    else
        hyprctl eval 'hl.config({ animations = { enabled = true }, decoration = { blur = { enabled = true } } })' >/dev/null 2>&1
    fi
fi

if command -v notify-send >/dev/null 2>&1; then
    if [ "$new" = "1" ]; then
        notify-send -a Cleamshin -t 2500 "Game mode" "Animations and blur disabled" 2>/dev/null || true
    else
        notify-send -a Cleamshin -t 2500 "Game mode" "Animations and blur enabled" 2>/dev/null || true
    fi
fi
