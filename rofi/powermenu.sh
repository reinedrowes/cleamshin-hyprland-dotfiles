#!/usr/bin/env bash
# Power menu in rofi.
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"

choice=$(printf '%s\n' "Lock" "Logout" "Sleep" "Reboot" "Shutdown" \
    | rofi -dmenu -i \
        -config "$BASE/rofi/config.rasi" \
        -theme "$BASE/rofi/themes/powermenu.rasi" \
        -p "Power")

[ -n "$choice" ] || exit 0

case "$choice" in
    Lock)     exec "$BASE/hypr/scripts/lock.sh" ;;
    Logout)   exec "$BASE/hypr/scripts/power.sh" exit ;;
    Sleep)    exec "$BASE/hypr/scripts/power.sh" suspend ;;
    Reboot)   exec "$BASE/hypr/scripts/power.sh" reboot ;;
    Shutdown) exec "$BASE/hypr/scripts/power.sh" shutdown ;;
esac
