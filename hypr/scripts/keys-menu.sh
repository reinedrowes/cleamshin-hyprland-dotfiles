#!/usr/bin/env bash
# Keybind cheat sheet in rofi.
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"

printf '%s\n' \
    "Super + T              Terminal" \
    "Super + E              File manager" \
    "Super + B              Browser" \
    "Super + A              App menu (rofi)" \
    "Super + Space          Island menu" \
    "Super + W              Wallpaper picker" \
    "Super + P              Power menu (wlogout)" \
    "Super + C              Yapfast" \
    "Super + D              Float / free window" \
    "Super + Shift + D      Center window" \
    "Super + L              Lock" \
    "Super + Q              Close window" \
    "Super + Shift + Q      Exit Hyprland" \
    "Super + F              Fullscreen" \
    "Super + Shift + F      Maximize" \
    "Super + Shift + Space  Toggle floating" \
    "Super + Shift + U      Utilities" \
    "Super + Shift + G      Game mode" \
    "Super + Shift + M      Do not disturb" \
    "Super + Shift + B      Island / Waybar" \
    "Super + Shift + R      Reload bar" \
    "Super + Shift + T      Theme picker" \
    "Super + K              Keybinds menu" \
    "Super + Shift + comma  Settings" \
    "Super + arrows / HJL   Focus" \
    "Super + Shift + arrows Move window" \
    "Super + Ctrl + arrows  Resize window" \
    "Super + 1..0           Workspaces" \
    "Super + Shift + 1..0   Move window to workspace" \
    "Super + S              Scratchpad" \
    "Print                  Screenshot region" \
    "Shift + Print          Screenshot full" \
    | rofi -dmenu -i -no-custom \
        -config "$BASE/rofi/config.rasi" \
        -theme "$BASE/rofi/themes/menu.rasi" \
        -p "Keybinds" >/dev/null
