#!/usr/bin/env bash
# Switches the bar backend between the Quickshell island and Waybar.
# Usage: bar-switch.sh [island|waybar|toggle]
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"

current=$(tr -d '[:space:]' < "$BASE/bar_backend" 2>/dev/null)
current=${current:-island}

case "${1:-$current}" in
    toggle) [ "$current" = "island" ] && backend=waybar || backend=island ;;
    waybar|island) backend="$1" ;;
    *) echo "usage: $0 [island|waybar|toggle]" >&2; exit 1 ;;
esac

printf '%s\n' "$backend" > "$BASE/bar_backend"

case "$backend" in
    waybar)
        pkill -x waybar 2>/dev/null
        if command -v waybar >/dev/null 2>&1; then
            waybar -c "${XDG_CONFIG_HOME:-$HOME/.config}/waybar/config.jsonc" \
                   -s "${XDG_CONFIG_HOME:-$HOME/.config}/waybar/style.css" >/dev/null 2>&1 &
        fi
        ;;
    island)
        pkill -x waybar 2>/dev/null
        ;;
esac

if command -v notify-send >/dev/null 2>&1; then
    notify-send -a Cleamshin -t 2500 "Bar" "Switched to $backend" 2>/dev/null || true
fi
