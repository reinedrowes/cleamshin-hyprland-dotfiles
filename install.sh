#!/usr/bin/env bash
# Cleamshin installer - links the dotfiles into ~/.config.
# Usage: ./install.sh [--no-reload]
set -euo pipefail

ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
NO_RELOAD=0

for arg in "$@"; do
    [ "$arg" = "--no-reload" ] && NO_RELOAD=1
done

say() { printf '\033[1;35m::\033[0m %s\n' "$*"; }

link() { # link <source> <target>
    local src="$1" dst="$2"
    mkdir -p "$(dirname "$dst")"

    if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$(readlink -f "$src")" ]; then
        return
    fi

    if [ -e "$dst" ] || [ -L "$dst" ]; then
        local bak="$dst.cleamshin-backup.$(date +%Y%m%d-%H%M%S)"
        mv "$dst" "$bak"
        say "Backed up $dst -> $bak"
    fi

    ln -sfn "$src" "$dst"
    say "Linked $dst -> $src"
}

# The dotfiles are reachable at ~/.config/cleamshin
mkdir -p "$CONFIG"
link "$ROOT" "$CONFIG/cleamshin"

# Hyprland, Quickshell and Rofi entry points
link "$CONFIG/cleamshin/hypr/hyprland.lua" "$CONFIG/hypr/hyprland.lua"
link "$CONFIG/cleamshin/quickshell" "$CONFIG/quickshell/cleamshin"
link "$CONFIG/cleamshin/rofi/config.rasi" "$CONFIG/rofi/config.rasi"
link "$CONFIG/cleamshin/kitty/kitty.conf" "$CONFIG/kitty/kitty.conf"
link "$CONFIG/cleamshin/wlogout/layout" "$CONFIG/wlogout/layout"
link "$CONFIG/cleamshin/waybar/config.jsonc" "$CONFIG/waybar/config.jsonc"
link "$CONFIG/cleamshin/waybar/style.css" "$CONFIG/waybar/style.css"
link "$CONFIG/cleamshin/waybar/base.css" "$CONFIG/waybar/base.css"

# Default file manager
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
mkdir -p "$APPS"
link "$CONFIG/cleamshin/apps/cleamshin-files.desktop" "$APPS/cleamshin-files.desktop"
if command -v xdg-mime >/dev/null 2>&1; then
    xdg-mime default cleamshin-files.desktop inode/directory || true
fi

chmod +x "$ROOT"/hypr/scripts/*.sh "$ROOT"/rofi/*.sh 2>/dev/null || true

# Initial theme
if [ ! -s "$ROOT/current_theme" ]; then
    echo "aurora" > "$ROOT/current_theme"
fi

if [ "$NO_RELOAD" -eq 1 ]; then
    "$ROOT/hypr/scripts/theme-set.sh" "$(cat "$ROOT/current_theme")" --no-reload --no-wallpaper || true
else
    "$ROOT/hypr/scripts/theme-set.sh" "$(cat "$ROOT/current_theme")" || true
fi

say "Installed. Log out and back in to start the island."
say "Theme picker: SUPER+SHIFT+T   Launcher: SUPER+D   Power: SUPER+Escape"
