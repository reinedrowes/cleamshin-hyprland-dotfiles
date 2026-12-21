#!/usr/bin/env bash
# Power actions for the island and rofi.
# Works with both legacy Hyprland dispatchers and Lua-mode Hyprland.

hypr_exit() {
    # Lua mode (Hyprland 0.55+)
    if hyprctl dispatch 'hl.dsp.exit()' >/dev/null 2>&1; then
        return
    fi
    # Legacy
    hyprctl dispatch exit >/dev/null 2>&1 || true
}

case "$1" in
    exit|logout)  hypr_exit ;;
    shutdown)     systemctl poweroff ;;
    reboot)       systemctl reboot ;;
    suspend)      systemctl suspend ;;
    hibernate)    systemctl hibernate ;;
    lock)         exec "$(dirname "$(readlink -f "$0")")/lock.sh" ;;
    *)
        echo "usage: $0 {exit|shutdown|reboot|suspend|hibernate|lock}" >&2
        exit 1
        ;;
esac
