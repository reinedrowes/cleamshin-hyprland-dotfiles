#!/usr/bin/env bash
# Starts the Cleamshin desktop services that are actually installed.
BASE="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../.." && pwd)"

have() { command -v "$1" >/dev/null 2>&1; }

# Wallpaper (awww when it is the engine)
if [ "$(cat "$BASE/wallpaper_engine" 2>/dev/null)" != "quickshell" ] && command -v awww-daemon >/dev/null 2>&1; then
    pgrep -x awww-daemon >/dev/null || awww-daemon >/dev/null 2>&1 &
fi
"$BASE/hypr/scripts/wallpaper.sh" >/dev/null 2>&1 &

# Island bar
if have qs; then
    qs -n -c cleamshin >/dev/null 2>&1 &
fi

# Polkit agent (GNOME agent preferred)
if [ -x /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 ]; then
    /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 >/dev/null 2>&1 &
elif have hyprpolkitagent; then
    hyprpolkitagent >/dev/null 2>&1 &
fi

# Network tray applet
if have nm-applet; then
    nm-applet --indicator >/dev/null 2>&1 &
fi

# Clipboard history
if have cliphist && have wl-paste; then
    wl-paste --type text --watch cliphist store >/dev/null 2>&1 &
    wl-paste --type image --watch cliphist store >/dev/null 2>&1 &
fi

# Notifications
if have mako; then
    pgrep -x mako >/dev/null || mako >/dev/null 2>&1 &
fi

# Idle management
if have hypridle; then
    hypridle >/dev/null 2>&1 &
fi

# Waybar, when it is the selected bar backend
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
if [ "$(cat "$BASE/bar_backend" 2>/dev/null)" = "waybar" ] && have waybar; then
    waybar -c "$config_dir/waybar/config.jsonc" -s "$config_dir/waybar/style.css" >/dev/null 2>&1 &
fi
