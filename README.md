# Cleamshin

My personal **Hyprland** dotfiles - a Fluent-inspired setup with a floating
**island bar** built in Quickshell: clock, CPU speed, RAM, workspaces, power,
a dashboard, devices, CPU & GPU, widgets (calendar / weather / clipboard), a
file browser, and a macOS-style control center.

By [@reinedrowes](https://github.com/reinedrowes) ·
[github.com/reinedrowes/cleamshin-hyprland-dotfiles](https://github.com/reinedrowes/cleamshin-hyprland-dotfiles) ·
[TikTok @reinedrowes](https://www.tiktok.com/@reinedrowes)

See [FEATURES.md](FEATURES.md) for the full feature list.

<img src="assets/wordmark.png" height="72"> <img src="assets/works-with.png" height="72">

![Cleamshin desktop](screenshots/desktop.jpg)

## Requirements

Works on **Arch Linux** and close Arch-based distros (EndeavourOS, CachyOS, …)
with Hyprland 0.55+.

> **Not supported:** Manjaro and Artix. Manjaro's delayed repos and tooling
> diverge too much, and Artix has no systemd, which several scripts rely on
> (`systemctl`, `systemd-inhibit`, `loginctl`, the polkit agent).

```bash
# core
sudo pacman -S hyprland quickshell rofi-wayland kitty xdg-utils python \
    ttf-jetbrains-mono-nerd noto-fonts fish xdg-desktop-portal-hyprland

# colors / wallpaper / bar (AUR packages - use yay/paru)
yay -S matugen awww                               # or swww/hyprpaper from pacman

# optional but recommended
sudo pacman -S waybar wlogout hyprlock hypridle \
    grim slurp wl-clipboard cliphist brightnessctl \
    networkmanager bluez bluez-utils polkit-gnome \
    playerctl curl fastfetch

# Rust tools
sudo pacman -S rust                               # or: rustup
```

`matugen` and `awww` are AUR packages, so install an AUR helper first
(`sudo pacman -S --needed base-devel git && yay` or `paru`).

## Install

```bash
git clone https://github.com/reinedrowes/cleamshin-hyprland-dotfiles.git ~/cleamshin
cd ~/cleamshin
./install.sh                 # link everything and build the Rust tools
# or: ./install.sh --install-deps   # also install packages, Rust and services
```

Options:

| Flag | Meaning |
| ---- | ------- |
| `--install-deps` | Install missing packages (pacman + AUR + Rust) and enable NetworkManager/Bluetooth |
| `--fish-shell` | Set fish as the login shell |
| `--tty-autostart` | Start Hyprland when logging in on tty1 (implies `--fish-shell`) |
| `--no-reload` | Do not reload Hyprland while installing |
| `--no-rust` | Skip building the Rust tools |

The installer links everything into `~/.config` (backing up existing files
with a `.cleamshin-backup.<timestamp>` suffix), builds the Rust tools into
`~/.local/bin`, registers the file manager as the default for directories,
configures fish (`~/.config/fish/conf.d/cleamshin-env.fish`), and
regenerates the theme colors. `--install-deps` needs an Arch-based system
with `sudo` (and an AUR helper such as `yay`/`paru` for `matugen`/`awww`).

Log out and back in (or run `hyprctl reload`) afterwards.

## What gets linked

| Source | Target |
| ------ | ------ |
| the repo | `~/.config/cleamshin` |
| `hypr/hyprland.lua` | `~/.config/hypr/hyprland.lua` |
| `hypr/hyprlock.conf` | `~/.config/hypr/hyprlock.conf` |
| `quickshell/` | `~/.config/quickshell/cleamshin` |
| `rofi/config.rasi` | `~/.config/rofi/config.rasi` |
| `kitty/kitty.conf` | `~/.config/kitty/kitty.conf` |
| `wlogout/layout` | `~/.config/wlogout/layout` |
| `gtk/gtk-3.0/*` | `~/.config/gtk-3.0/*` |
| `waybar/` | `~/.config/waybar/` (styles linked, `config.jsonc` generated) |
| `fastfetch/config.jsonc` | `~/.config/fastfetch/config.jsonc` |
| `apps/cleamshin-files.desktop` | `~/.local/share/applications/` |

## Keybinds

| Keys | Action |
| ---- | ------ |
| `Super+T` | Terminal (kitty) |
| `Super+E` | File manager |
| `Super+B` | Browser (firefox) |
| `Super+A` | App menu (rofi) |
| `Super+Space` | Island menu |
| `Super+W` | Wallpaper switcher (island) |
| `Super+Shift+T` | Theme switcher (island) |
| `Super+P` | Power menu (wlogout) |
| `Super+Shift+U` | Utilities |
| `Super+C` | Yapfast |
| `Super+D` | Float / free window |
| `Super+Shift+D` | Center window |
| `Super+L` | Lock |
| `Super+Q` | Close window |
| `Super+F` | Fullscreen |
| `Super+Shift+Space` | Toggle floating |
| `Super+arrows` / `HJ` | Focus |
| `Super+Shift+arrows` | Move window |
| `Super+Ctrl+arrows` | Resize window |
| `Super+1..0` | Workspaces |
| `Super+Shift+1..0` | Move window to workspace |
| `Super+S` | Scratchpad |
| `Super+K` | Keybinds menu |
| `Super+Shift+comma` | Settings app |
| `Super+Shift+B` | Island / Waybar |
| `Print` | Screenshot region |

## Themes

12 themes (Aurora, Blossom, Dusk, Frost, Horizon, Palms, Mist, Moonlit,
Sakura, Phlox, Velvet, Retro), each derived from its wallpaper with matugen.
Switch from the island carousel (`Super+Shift+T`), the Settings app, or:

```bash
hypr/scripts/theme-set.sh dusk
cleamshin-settings theme dusk
```

Colors are synchronized to the island, rofi, kitty, mako, Waybar and
hyprlock. Wallpaper engine is switchable between awww and a Quickshell layer.

## Layout

```
cleamshin/
├── hypr/
│   ├── hyprland.lua        # entry point
│   ├── monitors.lua  environment.lua  appearance.lua
│   ├── animations.lua      # Fluent motion, slide windowsIn/Out
│   ├── keybinds.lua  rules.lua  autostart.lua  game-mode.lua
│   ├── theme.lua           # loads the active palette
│   ├── themes/*.lua        # 12 palettes
│   ├── hyprlock.conf
│   ├── scripts/            # theme, wallpaper, dock, utils, screenshots…
│   └── legacy-conf/        # old .conf version (pre-Lua Hyprland)
├── quickshell/             # the island, dock, OSD, settings app
├── rofi/                   # grid launcher + themes + pin picker
├── waybar/                 # alternative bar (config + CSS)
├── wlogout/  kitty/  gtk/  fastfetch/  fish/
├── settings-rs/            # Rust settings CLI + file manager (TUI/GUI)
├── apps/  assets/  device/  wallpapers/
├── install.sh  FEATURES.md  README.md
└── current_theme  island_*  dock_*  …   # live state files
```

## Rust tools

`settings-rs/` builds three binaries:

- `cleamshin-settings` – settings CLI (theme, shape, position, size, dock…)
- `cleamshin-files` – lightweight TUI file manager (~2.5 MB RAM)
- `cleamshin-files-gui` – Dolphin-style GUI file manager (default for folders)

See [settings-rs/README.md](settings-rs/README.md).

## Notes

- State lives in small files at the repo root (`current_theme`, `island_shape`,
  `island_position`, `island_size`, `dock_enabled`, `dock_pins`, …) that both
  the QML shell and the Rust tools read and watch.
- Wallpapers and the device picture are under `wallpapers/` and `device/`;
  insert a device picture from Settings → System → Device picture.
- `hypr/legacy-conf/` keeps the old `.conf` configuration for older
  Hyprland builds; Hyprland 0.55+ uses the Lua config.
