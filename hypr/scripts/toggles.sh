#!/usr/bin/env bash
# Wi-Fi / Bluetooth / night light / caffeine for the control center.

runtime="${XDG_RUNTIME_DIR:-/tmp}"
nl_pid="$runtime/cleamshin-nightlight.pid"
cf_pid="$runtime/cleamshin-caffeine.pid"

wifi_state() {
    if command -v nmcli >/dev/null 2>&1; then
        if [ "$(timeout 1 nmcli radio wifi 2>/dev/null)" = "enabled" ]; then echo 1; else echo 0; fi
    fi
}

bt_state() {
    if command -v bluetoothctl >/dev/null 2>&1; then
        if timeout 1 bluetoothctl show 2>/dev/null | grep -q 'Powered: yes'; then echo 1; else echo 0; fi
    fi
}

night_available() {
    command -v hyprsunset >/dev/null 2>&1 || command -v gammastep >/dev/null 2>&1 || command -v wlsunset >/dev/null 2>&1
}

night_state() {
    if [ -f "$nl_pid" ] && kill -0 "$(cat "$nl_pid" 2>/dev/null)" 2>/dev/null; then echo 1; else echo 0; fi
}

caffeine_state() {
    if [ -f "$cf_pid" ] && kill -0 "$(cat "$cf_pid" 2>/dev/null)" 2>/dev/null; then echo 1; else echo 0; fi
}

dnd_state() {
    if command -v makoctl >/dev/null 2>&1; then
        if makoctl mode 2>/dev/null | grep -qx 'do-not-disturb'; then echo 1; else echo 0; fi
    fi
}

toggle_dnd() {
    command -v makoctl >/dev/null 2>&1 || return
    if makoctl mode 2>/dev/null | grep -qx 'do-not-disturb'; then
        makoctl mode -r do-not-disturb
    else
        makoctl mode -a do-not-disturb
    fi
}

toggle_night() {
    if [ "$(night_state)" = 1 ]; then
        kill "$(cat "$nl_pid")" 2>/dev/null
        rm -f "$nl_pid"
        return
    fi
    if command -v hyprsunset >/dev/null 2>&1; then
        hyprsunset -t 3500 >/dev/null 2>&1 &
    elif command -v gammastep >/dev/null 2>&1; then
        gammastep -O 3500 >/dev/null 2>&1 &
    elif command -v wlsunset >/dev/null 2>&1; then
        wlsunset -t 3500 >/dev/null 2>&1 &
    else
        notify-send -a Cleamshin "Night light" "Install hyprsunset or gammastep" 2>/dev/null
        exit 1
    fi
    echo $! > "$nl_pid"
}

toggle_caffeine() {
    if [ "$(caffeine_state)" = 1 ]; then
        kill "$(cat "$cf_pid")" 2>/dev/null
        rm -f "$cf_pid"
        if command -v hypridle >/dev/null 2>&1 && ! pgrep -x hypridle >/dev/null; then
            hypridle >/dev/null 2>&1 &
        fi
        return
    fi
    systemd-inhibit --what=idle:sleep --mode=block --why="Cleamshin caffeine" sleep infinity >/dev/null 2>&1 &
    echo $! > "$cf_pid"
    pkill -x hypridle 2>/dev/null || true
}

case "${1:-status}" in
    status)
        w=$(wifi_state)
        b=$(bt_state)
        d=$(dnd_state)
        printf 'wifi=%s wifiAvailable=%s bt=%s btAvailable=%s night=%s nightAvailable=%s caffeine=%s dnd=%s dndAvailable=%s\n' \
            "${w:-0}" "$([ -n "$w" ] && echo 1 || echo 0)" \
            "${b:-0}" "$([ -n "$b" ] && echo 1 || echo 0)" \
            "$(night_state)" "$(night_available && echo 1 || echo 0)" \
            "$(caffeine_state)" \
            "${d:-0}" "$([ -n "$d" ] && echo 1 || echo 0)"
        ;;
    wifi)
        command -v nmcli >/dev/null 2>&1 || exit 0
        if [ "$(timeout 2 nmcli radio wifi 2>/dev/null)" = "enabled" ]; then
            timeout 5 nmcli radio wifi off
        else
            timeout 5 nmcli radio wifi on
        fi
        ;;
    bt)
        command -v bluetoothctl >/dev/null 2>&1 || exit 0
        if timeout 2 bluetoothctl show 2>/dev/null | grep -q 'Powered: yes'; then
            timeout 5 bluetoothctl power off
        else
            timeout 5 bluetoothctl power on
        fi
        ;;
    nightlight)
        toggle_night
        ;;
    caffeine)
        toggle_caffeine
        ;;
    dnd)
        toggle_dnd
        ;;
    *)
        echo "usage: $0 {status|wifi|bt|nightlight|caffeine|dnd}" >&2
        exit 1
        ;;
esac
