#!/usr/bin/env bash
# Cleamshin installer - links the dotfiles into ~/.config and builds the
# Rust tools.
#
# Usage: ./install.sh [--no-reload] [--no-rust] [--tty-autostart]
set -euo pipefail

ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
NO_RELOAD=0
NO_RUST=0
TTY_AUTOSTART=0

for arg in "$@"; do
    case "$arg" in
        --no-reload) NO_RELOAD=1 ;;
        --no-rust) NO_RUST=1 ;;
        --tty-autostart) TTY_AUTOSTART=1 ;;
        *) echo "unknown option: $arg" >&2; exit 2 ;;
    esac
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

# ---------------- configs ----------------
mkdir -p "$CONFIG"
link "$ROOT" "$CONFIG/cleamshin"

# Hyprland
link "$CONFIG/cleamshin/hypr/hyprland.lua" "$CONFIG/hypr/hyprland.lua"
link "$CONFIG/cleamshin/hypr/hyprlock.conf" "$CONFIG/hypr/hyprlock.conf"

# Shell / bar / launcher
link "$CONFIG/cleamshin/quickshell" "$CONFIG/quickshell/cleamshin"
link "$CONFIG/cleamshin/rofi/config.rasi" "$CONFIG/rofi/config.rasi"

# Terminal, logout menu, notifications, GTK apps
link "$CONFIG/cleamshin/kitty/kitty.conf" "$CONFIG/kitty/kitty.conf"
link "$CONFIG/cleamshin/wlogout/layout" "$CONFIG/wlogout/layout"
link "$CONFIG/cleamshin/gtk/gtk-3.0/settings.ini" "$CONFIG/gtk-3.0/settings.ini"
link "$CONFIG/cleamshin/gtk/gtk-3.0/gtk.css" "$CONFIG/gtk-3.0/gtk.css"

# Waybar (optional backend)
link "$CONFIG/cleamshin/waybar/config.jsonc" "$CONFIG/waybar/config.jsonc"
link "$CONFIG/cleamshin/waybar/style.css" "$CONFIG/waybar/style.css"
link "$CONFIG/cleamshin/waybar/base.css" "$CONFIG/waybar/base.css"

# Fastfetch
link "$CONFIG/cleamshin/fastfetch/config.jsonc" "$CONFIG/fastfetch/config.jsonc"

# Default file manager
mkdir -p "$DATA/applications"
link "$CONFIG/cleamshin/apps/cleamshin-files.desktop" "$DATA/applications/cleamshin-files.desktop"
if command -v xdg-mime >/dev/null 2>&1; then
    xdg-mime default cleamshin-files.desktop inode/directory || true
fi

# Optional: start Hyprland from tty1
if [ "$TTY_AUTOSTART" -eq 1 ]; then
    link "$CONFIG/cleamshin/fish/cleamshin-tty.fish" "$CONFIG/fish/conf.d/cleamshin-tty.fish"
fi

# ---------------- rust tools ----------------
if [ "$NO_RUST" -eq 0 ]; then
    CARGO="$(command -v cargo || true)"
    [ -z "$CARGO" ] && [ -x "$HOME/.cargo/bin/cargo" ] && CARGO="$HOME/.cargo/bin/cargo"

    if [ -n "${CARGO:-}" ]; then
        say "Building Rust tools (this can take a few minutes the first time)"
        (cd "$ROOT/settings-rs" && "$CARGO" build --release)
        mkdir -p "$HOME/.local/bin"
        for bin in cleamshin-settings cleamshin-files cleamshin-files-gui; do
            install -m755 "$ROOT/settings-rs/target/release/$bin" "$HOME/.local/bin/$bin"
            say "Installed ~/.local/bin/$bin"
        done
    else
        say "cargo not found - skipping Rust tools (install rustup, then rerun)"
    fi
fi

# ---------------- permissions and generated files ----------------
chmod +x "$ROOT"/hypr/scripts/*.sh "$ROOT"/rofi/*.sh 2>/dev/null || true

if [ ! -s "$ROOT/current_theme" ]; then
    echo "aurora" > "$ROOT/current_theme"
fi

# Regenerate theme colors (rofi, kitty, mako, waybar, hyprlock)
if [ "$NO_RELOAD" -eq 1 ]; then
    "$ROOT/hypr/scripts/theme-set.sh" "$(cat "$ROOT/current_theme")" --no-reload --no-wallpaper || true
else
    "$ROOT/hypr/scripts/theme-set.sh" "$(cat "$ROOT/current_theme")" || true
fi

# Render the Waybar layout once
"$ROOT/hypr/scripts/waybar-set.sh" >/dev/null 2>&1 || true

say "Installed. Log out and back in to start the island."
say "Theme: SUPER+SHIFT+T   Launcher: SUPER+A   Power: SUPER+P   Settings: SUPER+SHIFT+comma"
