#!/usr/bin/env bash
# Cleamshin installer - links the dotfiles into ~/.config and builds the
# Rust tools.
#
# Usage: ./install.sh [options]
#   --no-reload       Do not reload Hyprland while installing
#   --no-rust         Skip building the Rust tools
#   --tty-autostart   Start Hyprland when logging in on tty1
#   --device-image <path>  Folder or image for the Devices-tab picture
#   -h, --help        Show this help
set -euo pipefail

ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"

NO_RELOAD=0
NO_RUST=0
TTY_AUTOSTART=0
DEVICE_IMAGE=""
WARNINGS=()

while [ $# -gt 0 ]; do
    case "$1" in
        --no-reload) NO_RELOAD=1 ;;
        --no-rust) NO_RUST=1 ;;
        --tty-autostart) TTY_AUTOSTART=1 ;;
        --device-image)
            DEVICE_IMAGE="${2:-}"
            shift
            ;;
        --device-image=*) DEVICE_IMAGE="${1#*=}" ;;
        -h|--help)
            sed -n '2,11p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "unknown option: $1 (see --help)" >&2
            exit 2
            ;;
    esac
    shift
done

if [ -t 1 ]; then
    BOLD=$'\033[1m'; DIM=$'\033[2m'; PINK=$'\033[1;35m'; YELLOW=$'\033[1;33m'; GREEN=$'\033[1;32m'; RESET=$'\033[0m'
else
    BOLD=""; DIM=""; PINK=""; YELLOW=""; GREEN=""; RESET=""
fi

say()  { printf '%s::%s %s\n' "$PINK" "$RESET" "$*"; }
step() { printf '\n%s== %s ==%s\n' "$BOLD" "$*" "$RESET"; }
warn() { printf '%s!!%s %s\n' "$YELLOW" "$RESET" "$*"; WARNINGS+=("$*"); }
ok()   { printf '%s✓%s %s\n' "$GREEN" "$RESET" "$*"; }

have() { command -v "$1" >/dev/null 2>&1; }

banner() {
    cat <<'EOF'
╭──────────────────────────────────────────────────╮
│                                                  │
│   ____ _                          _     _        │
│  / ___| | ___  __ _ _ __ ___  ___| |__ (_) _ __   │
│ | |   | |/ _ \/ _` | '_ ` _ \/ __| '_ \| | '_ \  │
│ | |___| |  __/ (_| | | | | | \__ \ | | | | | | | │
│  \____|_|\___|\__,_|_| |_| |_|___/_| |_|_|_| |_| │
│                                                  │
╰──────────────────────────────────────────────────╯
EOF
}

detect_distro() {
    [ -r /etc/os-release ] || { DISTRO_ID=""; DISTRO_LIKE=""; DISTRO_NAME="Linux"; return; }
    local info
    info=$(sh -c '. /etc/os-release; printf "%s|%s|%s" "${ID:-}" "${ID_LIKE:-}" "${PRETTY_NAME:-${NAME:-Linux}}"')
    DISTRO_ID="${info%%|*}"
    info="${info#*|}"
    DISTRO_LIKE="${info%%|*}"
    DISTRO_NAME="${info#*|}"
}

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
    ok "Linked $dst"
}

banner

# ------------------------------------------------------------------
step "Checking dependencies"
# ------------------------------------------------------------------
detect_distro
say "Detected: ${DISTRO_NAME} (id: ${DISTRO_ID:-unknown})"

case "$DISTRO_ID" in
    manjaro)
        warn "Manjaro is not supported (delayed repos and different tooling)"
        ;;
    artix)
        warn "Artix is not supported (no systemd)"
        ;;
    arch|cachyos|endeavouros|garuda|arcolinux|rebornos)
        ok "Supported Arch-based distro"
        ;;
    *)
        case "$DISTRO_LIKE" in
            *arch*) ok "Arch-based (via ID_LIKE)" ;;
            *) warn "This does not look Arch-based - dependencies may be missing" ;;
        esac
        ;;
esac

# Pin the detected distro logo for the Devices tab.
distro_logo=""
for d in /usr/share/icons /usr/share/pixmaps "$HOME/.local/share/icons"; do
    for n in "$DISTRO_ID" archlinux arch linux; do
        for ext in svg png; do
            if [ -f "$d/$n.$ext" ]; then
                distro_logo="$d/$n.$ext"
                break 3
            fi
        done
    done
done
if [ -n "$distro_logo" ]; then
    mkdir -p "$ROOT/assets"
    rm -f "$ROOT"/assets/distro-logo.*
    cp "$distro_logo" "$ROOT/assets/distro-logo.${distro_logo##*.}"
    ok "Distro logo: $distro_logo"
else
    warn "No distro logo found for ${DISTRO_ID:-this distro}"
fi

for cmd in hyprland qs rofi kitty; do
    have "$cmd" || warn "$cmd is not installed - see the Requirements section in README.md"
done
have matugen || warn "matugen is not installed - theme colors will use the built-in palette"
have waybar || say "Waybar not installed (optional alternative bar)"
have python3 || warn "python3 is not installed - some color generation will be skipped"

# ------------------------------------------------------------------
step "Linking configuration"
# ------------------------------------------------------------------
mkdir -p "$CONFIG"
link "$ROOT" "$CONFIG/cleamshin"

# Hyprland
link "$CONFIG/cleamshin/hypr/hyprland.lua" "$CONFIG/hypr/hyprland.lua"
link "$CONFIG/cleamshin/hypr/hyprlock.conf" "$CONFIG/hypr/hyprlock.conf"

# Shell / bar / launcher
link "$CONFIG/cleamshin/quickshell" "$CONFIG/quickshell/cleamshin"
link "$CONFIG/cleamshin/rofi/config.rasi" "$CONFIG/rofi/config.rasi"

# Terminal, logout menu, GTK apps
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
if have xdg-mime; then
    xdg-mime default cleamshin-files.desktop inode/directory || true
fi

# Optional: start Hyprland from tty1
if [ "$TTY_AUTOSTART" -eq 1 ]; then
    link "$CONFIG/cleamshin/fish/cleamshin-tty.fish" "$CONFIG/fish/conf.d/cleamshin-tty.fish"
fi

# ------------------------------------------------------------------
step "Device picture"
# ------------------------------------------------------------------
device_dir="$ROOT/device"
mkdir -p "$device_dir"

source_path="$DEVICE_IMAGE"
if [ -z "$source_path" ] && [ -t 0 ]; then
    printf 'Folder or image with the device picture [%s]: ' "$device_dir"
    read -r answer || answer=""
    [ -n "$answer" ] && source_path="$answer"
fi

is_image() {
    case "${1,,}" in
        *.png|*.jpg|*.jpeg|*.webp) return 0 ;;
        *) return 1 ;;
    esac
}

if [ -n "$source_path" ]; then
    if [ -d "$source_path" ]; then
        found=$(find "$source_path" -maxdepth 1 -type f \
            \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) \
            -print -quit 2>/dev/null || true)
    elif [ -f "$source_path" ] && is_image "$source_path"; then
        found="$source_path"
    else
        found=""
    fi

    if [ -n "$found" ]; then
        for old in "$device_dir"/images.* "$device_dir"/device.*; do
            [ -f "$old" ] && mv -f "$old" "$device_dir/previous-image.bak"
        done
        ext="${found##*.}"
        cp "$found" "$device_dir/images.$ext"
        ok "Device picture: $(basename "$found")"
    else
        warn "No picture found in $source_path"
    fi
else
    existing=$(find "$device_dir" -maxdepth 1 -type f \
        \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) \
        -print -quit 2>/dev/null || true)
    if [ -n "$existing" ]; then
        ok "Using existing device picture: $(basename "$existing")"
    else
        say "No device picture yet - add one later in Settings -> System"
    fi
fi

# ------------------------------------------------------------------
step "Rust tools"
# ------------------------------------------------------------------
if [ "$NO_RUST" -eq 1 ]; then
    say "Skipped (--no-rust)"
else
    CARGO="$(command -v cargo || true)"
    if [ -z "$CARGO" ] && [ -x "$HOME/.cargo/bin/cargo" ]; then
        CARGO="$HOME/.cargo/bin/cargo"
    fi

    if [ -z "$CARGO" ]; then
        warn "cargo not found - skipping the Rust tools (install rustup, then rerun)"
    elif ! (cd "$ROOT/settings-rs" && "$CARGO" build --release); then
        warn "Rust build failed - the rest is installed, rerun later for the tools"
    else
        mkdir -p "$HOME/.local/bin"
        for bin in cleamshin-settings cleamshin-files cleamshin-files-gui; do
            install -m755 "$ROOT/settings-rs/target/release/$bin" "$HOME/.local/bin/$bin"
            ok "Installed ~/.local/bin/$bin"
        done
        case ":$PATH:" in
            *":$HOME/.local/bin:"*) ;;
            *) warn "~/.local/bin is not in PATH - add it to use the tools" ;;
        esac
    fi
fi

# ------------------------------------------------------------------
step "Finishing"
# ------------------------------------------------------------------
chmod +x "$ROOT"/hypr/scripts/*.sh "$ROOT"/rofi/*.sh 2>/dev/null || true

if [ ! -s "$ROOT/current_theme" ]; then
    echo "aurora" > "$ROOT/current_theme"
fi

# Regenerate theme colors (rofi, kitty, mako, waybar, hyprlock)
if [ "$NO_RELOAD" -eq 1 ]; then
    "$ROOT/hypr/scripts/theme-set.sh" "$(cat "$ROOT/current_theme")" --no-reload --no-wallpaper || warn "theme colors were not fully regenerated"
else
    "$ROOT/hypr/scripts/theme-set.sh" "$(cat "$ROOT/current_theme")" || warn "theme colors were not fully regenerated"
fi

"$ROOT/hypr/scripts/waybar-set.sh" >/dev/null 2>&1 || true

# ------------------------------------------------------------------
step "Done"
# ------------------------------------------------------------------
if [ "${#WARNINGS[@]}" -gt 0 ]; then
    printf '%sWarnings:%s\n' "$YELLOW" "$RESET"
    for w in "${WARNINGS[@]}"; do printf '  - %s\n' "$w"; done
fi

say "Log out and back in to start the island (or run: qs -n -c cleamshin &)."
say "Theme: SUPER+SHIFT+T   Launcher: SUPER+A   Power: SUPER+P   Settings: SUPER+SHIFT+comma"
