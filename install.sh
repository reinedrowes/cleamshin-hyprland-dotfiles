#!/usr/bin/env bash
# Cleamshin installer - links the dotfiles into ~/.config, optionally
# installs the dependencies and builds the Rust tools.
set -euo pipefail

ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"

NO_RELOAD=0
NO_RUST=0
TTY_AUTOSTART=0
INSTALL_DEPS=0
FISH_SHELL=0
DEVICE_IMAGE=""
WARNINGS=()

usage() {
    cat <<'EOF'
Usage: ./install.sh [options]

  --install-deps        Install missing packages (pacman, AUR, Rust) and
                        enable the NetworkManager/Bluetooth services
  --fish-shell          Set fish as the login shell
  --tty-autostart       Start Hyprland on tty1 (implies --fish-shell)
  --no-reload           Do not reload Hyprland while installing
  --no-rust             Skip building the Rust tools
  --device-image <path> Folder or image for the Devices-tab picture
  -h, --help            Show this help
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --install-deps) INSTALL_DEPS=1 ;;
        --fish-shell) FISH_SHELL=1 ;;
        --tty-autostart) TTY_AUTOSTART=1; FISH_SHELL=1 ;;
        --no-reload) NO_RELOAD=1 ;;
        --no-rust) NO_RUST=1 ;;
        --device-image)
            DEVICE_IMAGE="${2:-}"
            shift
            ;;
        --device-image=*) DEVICE_IMAGE="${1#*=}" ;;
        -h|--help) usage; exit 0 ;;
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

# Packages installed by --install-deps. Keep this list in sync with README.md.
PACMAN_PKGS=(
    # core
    hyprland quickshell rofi kitty xdg-utils python
    ttf-jetbrains-mono-nerd noto-fonts fish
    # bar, lock, screenshots, clipboard
    waybar hyprlock hypridle grim slurp wl-clipboard cliphist mako
    brightnessctl playerctl curl fastfetch
    # desktop integration
    networkmanager bluez bluez-utils polkit-gnome
    xdg-desktop-portal-hyprland
    # device picture background removal (rembg can be used instead)
    imagemagick
)
# wlogout is not in the official repos; rofi-wayland is an AUR alternative
# to the rofi package above.
AUR_PKGS=(matugen awww wlogout)

install_deps() {
    if ! have pacman; then
        warn "--install-deps only supports Arch-based systems; install the packages manually"
        return
    fi

    local -a SUDO=()
    if [ "$(id -u)" -ne 0 ]; then
        if have sudo; then
            SUDO=(sudo)
        else
            warn "sudo is required to install packages"
            return
        fi
    fi

    local -a pkgs=()
    local p
    for p in "${PACMAN_PKGS[@]}"; do
        pacman -Qq "$p" >/dev/null 2>&1 && continue
        # rofi-wayland (AUR) provides the same binary as rofi; don't force a swap.
        if [ "$p" = "rofi" ] && pacman -Qq rofi-wayland >/dev/null 2>&1; then
            continue
        fi
        pkgs+=("$p")
    done
    if [ "${#pkgs[@]}" -gt 0 ]; then
        say "pacman: ${pkgs[*]}"
        "${SUDO[@]}" pacman -S --needed --noconfirm "${pkgs[@]}" || warn "pacman failed - install the packages above manually"
    else
        ok "Pacman packages already installed"
    fi

    # AUR packages (an AUR helper is needed for these).
    local -a aur_missing=()
    for p in "${AUR_PKGS[@]}"; do
        pacman -Qq "$p" >/dev/null 2>&1 || aur_missing+=("$p")
    done
    if [ "${#aur_missing[@]}" -gt 0 ]; then
        local helper=""
        local h
        for h in yay paru; do
            if have "$h"; then helper="$h"; break; fi
        done
        if [ -n "$helper" ]; then
            say "AUR ($helper): ${aur_missing[*]}"
            "$helper" -S --needed --noconfirm "${aur_missing[@]}" || warn "AUR install failed - install ${aur_missing[*]} manually"
        else
            warn "No AUR helper found - install ${aur_missing[*]} with yay/paru (or from the AUR)"
        fi
    fi

    # Rust toolchain for the settings engine and file managers.
    if ! have cargo; then
        if have rustup; then
            say "rustup: installing the stable toolchain"
            rustup default stable || warn "rustup failed - run 'rustup default stable' manually"
        else
            say "pacman: rust"
            "${SUDO[@]}" pacman -S --needed --noconfirm rust || warn "could not install rust"
        fi
    fi

    # Services used by the bar applets.
    if [ -d /run/systemd/system ]; then
        "${SUDO[@]}" systemctl enable --now NetworkManager >/dev/null 2>&1 \
            || warn "could not enable NetworkManager"
        if pacman -Qq bluez >/dev/null 2>&1; then
            "${SUDO[@]}" systemctl enable --now bluetooth >/dev/null 2>&1 \
                || warn "could not enable bluetooth"
        fi
    fi
}

setup_fish() {
    if ! have fish; then
        warn "fish is not installed - skipping the fish setup"
        return
    fi

    local fish_dir="${XDG_CONFIG_HOME:-$HOME/.config}/fish"
    mkdir -p "$fish_dir/conf.d"

    cat > "$fish_dir/conf.d/cleamshin-env.fish" <<'EOF'
# Added by the Cleamshin installer: the Rust tools live in ~/.local/bin.
if test -d "$HOME/.local/bin"
    fish_add_path --prepend --global "$HOME/.local/bin"
end
EOF
    ok "Fish environment: $fish_dir/conf.d/cleamshin-env.fish"

    if [ "$TTY_AUTOSTART" -eq 1 ]; then
        link "$ROOT/fish/cleamshin-tty.fish" "$fish_dir/conf.d/cleamshin-tty.fish"
    fi

    if [ "$FISH_SHELL" -eq 1 ]; then
        local fish_bin login_shell
        fish_bin="$(command -v fish)"
        login_shell="$(getent passwd "${USER:-$(id -un)}" 2>/dev/null | cut -d: -f7 || true)"
        if [ "$login_shell" = "$fish_bin" ]; then
            ok "Fish is already the login shell"
        elif [ -t 0 ]; then
            say "Changing the login shell to $fish_bin (chsh may ask for your password)"
            chsh -s "$fish_bin" || warn "could not change the login shell - run: chsh -s $fish_bin"
        else
            warn "Not an interactive terminal - run: chsh -s $fish_bin"
        fi
    fi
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

if [ "$INSTALL_DEPS" -eq 1 ]; then
    install_deps
fi

missing_required=()
missing_optional=()

require_cmd() { have "$1" || missing_required+=("$2"); }
optional_cmd() { have "$1" || missing_optional+=("$2"); }

if ! have hyprland && ! have Hyprland; then missing_required+=(hyprland); fi
require_cmd qs quickshell
require_cmd rofi rofi
require_cmd kitty kitty
require_cmd python3 python
require_cmd fish fish
require_cmd matugen matugen
optional_cmd awww awww
optional_cmd waybar waybar
optional_cmd wlogout wlogout
optional_cmd hyprlock hyprlock
optional_cmd grim grim
optional_cmd slurp slurp
optional_cmd wl-copy wl-clipboard
optional_cmd cliphist cliphist
optional_cmd mako mako
optional_cmd brightnessctl brightnessctl
optional_cmd playerctl playerctl
optional_cmd curl curl
optional_cmd fastfetch fastfetch

if [ "${#missing_required[@]}" -gt 0 ]; then
    warn "Missing required: ${missing_required[*]} (see README.md, or rerun with --install-deps)"
else
    ok "Required dependencies found"
fi
if [ "${#missing_optional[@]}" -gt 0 ]; then
    say "Optional, not installed: ${missing_optional[*]}"
fi

# Pin the detected distro logo for the Devices tab. It is written to the
# data dir (not the git checkout) so the repo stays clean.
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
    mkdir -p "$DATA/cleamshin"
    rm -f "$DATA/cleamshin"/distro-logo.*
    cp "$distro_logo" "$DATA/cleamshin/distro-logo.${distro_logo##*.}"
    ok "Distro logo: $distro_logo"
else
    warn "No distro logo found for ${DISTRO_ID:-this distro}"
fi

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
link "$CONFIG/cleamshin/gtk/gtk-4.0/settings.ini" "$CONFIG/gtk-4.0/settings.ini"

# Dark mode for GTK/libadwaita apps (Qt follows GTK via the platform theme).
if have gsettings && [ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]; then
    gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
    gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark' 2>/dev/null || true
    ok "GTK color scheme: prefer-dark"
fi

# Waybar (optional backend). config.jsonc is rendered by waybar-set.sh
# (it embeds the bar position), so only the styles are linked here.
link "$CONFIG/cleamshin/waybar/style.css" "$CONFIG/waybar/style.css"
link "$CONFIG/cleamshin/waybar/base.css" "$CONFIG/waybar/base.css"

# Fastfetch
link "$CONFIG/cleamshin/fastfetch/config.jsonc" "$CONFIG/fastfetch/config.jsonc"

# Notifications (the config itself is generated by theme-set.sh)
mkdir -p "$CONFIG/mako"

# Default file manager. The desktop entry is generated with an absolute
# Exec path because launchers do not always inherit ~/.local/bin in PATH.
mkdir -p "$DATA/applications"
desktop_src="$CONFIG/cleamshin/apps/cleamshin-files.desktop"
desktop_dst="$DATA/applications/cleamshin-files.desktop"
if [ -f "$desktop_src" ]; then
    sed "s|^Exec=cleamshin-files-gui|Exec=$HOME/.local/bin/cleamshin-files-gui|" \
        "$desktop_src" > "$desktop_dst.tmp"
    grep -q '^TryExec=' "$desktop_dst.tmp" \
        || sed -i "/^Exec=/i TryExec=$HOME/.local/bin/cleamshin-files-gui" "$desktop_dst.tmp"
    mv -f "$desktop_dst.tmp" "$desktop_dst"
    ok "Desktop entry: $desktop_dst"
fi

# App icon for the desktop entry.
icon_src="$CONFIG/cleamshin/assets/cleamshin-files.svg"
icon_dst="$DATA/icons/hicolor/scalable/apps/cleamshin-files.svg"
if [ -f "$icon_src" ]; then
    mkdir -p "$(dirname "$icon_dst")"
    cp -f "$icon_src" "$icon_dst"
    ok "Icon: $icon_dst"
fi
if have xdg-mime; then
    xdg-mime default cleamshin-files.desktop inode/directory || true
fi
if have update-desktop-database; then
    update-desktop-database "$DATA/applications" >/dev/null 2>&1 || true
fi

# Fish (PATH snippet, optional tty autostart and login shell)
setup_fish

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
        result=$(bash "$ROOT/hypr/scripts/device-image.sh" "$found" "$device_dir")
        ok "Device picture: $(basename "$found") -> $(basename "$result")"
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
        warn "cargo not found - skipping the Rust tools (install rust/rustup, then rerun)"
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
            *) warn "~/.local/bin is not in PATH - the fish snippet adds it on the next login" ;;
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
