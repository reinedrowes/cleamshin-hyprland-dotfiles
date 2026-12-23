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

- **Arch Linux** or a close Arch-based distro (EndeavourOS, CachyOS, Garuda, …)
- **Hyprland 0.55+** - the config uses Hyprland's Lua configuration
- A Wayland session and the usual Arch tooling (`pacman`, `git`, `sudo`)

> **Not supported:** Manjaro and Artix. Manjaro's delayed repos and tooling
> diverge too much, and Artix has no systemd, which several scripts rely on
> (`systemctl`, `systemd-inhibit`, `loginctl`, the polkit agent).

The easiest way to get everything is the installer - see [Install](#install):

```bash
./install.sh --install-deps
```

It installs the packages below with `pacman` (AUR packages through
`yay`/`paru`), installs Rust if `cargo` is missing, and enables
NetworkManager and Bluetooth.

### Packages

| What | Packages |
| ---- | -------- |
| Core | `hyprland` `quickshell` `rofi` `kitty` `xdg-utils` `python` `fish` `xdg-desktop-portal-hyprland` |
| Fonts | `ttf-jetbrains-mono-nerd` `noto-fonts` |
| Themes / wallpaper / logout (AUR) | `matugen` `awww` `wlogout` (or `swww`/`hyprpaper`) |
| Lock screen / idle | `hyprlock` `hypridle` |
| Bar, notifications, screenshots, clipboard | `waybar` `mako` `grim` `slurp` `wl-clipboard` `cliphist` `brightnessctl` `playerctl` `curl` `fastfetch` |
| Device picture | `imagemagick` (background removal; `rembg` or `ffmpeg` also work) |
| Desktop services | `networkmanager` `bluez` `bluez-utils` `polkit-gnome` |
| Rust tools | `rust` (or `rustup`) |

To install by hand:

```bash
sudo pacman -S --needed hyprland quickshell rofi kitty xdg-utils python \
    fish xdg-desktop-portal-hyprland ttf-jetbrains-mono-nerd noto-fonts

# AUR packages (install an AUR helper first if you have none):
#   sudo pacman -S --needed base-devel git
#   then install yay or paru
yay -S --needed matugen awww wlogout

sudo pacman -S --needed waybar hyprlock hypridle mako grim slurp \
    wl-clipboard cliphist brightnessctl playerctl curl fastfetch \
    networkmanager bluez bluez-utils polkit-gnome imagemagick

sudo pacman -S --needed rust          # or: rustup default stable
```

`rofi-wayland` (AUR) works too instead of `rofi`. `awww` is the default
wallpaper engine; the wallpaper script also falls back to `swww`,
`hyprpaper` or `swaybg`.

## Install

```bash
git clone https://github.com/reinedrowes/cleamshin-hyprland-dotfiles.git ~/cleamshin
cd ~/cleamshin

./install.sh --install-deps   # packages + links + Rust tools + theme
# or, when the dependencies are already installed:
./install.sh
```

### Options

| Flag | Meaning |
| ---- | ------- |
| `--install-deps` | Install missing packages (pacman + AUR + Rust) and enable NetworkManager/Bluetooth |
| `--fish-shell` | Set fish as the login shell |
| `--tty-autostart` | Start Hyprland when logging in on tty1 (implies `--fish-shell`) |
| `--no-reload` | Do not reload Hyprland while installing |
| `--no-rust` | Skip building the Rust tools |
| `--device-image <path>` | Folder or image for the Devices-tab picture |

### What the installer does

- backs up conflicting files as `<file>.cleamshin-backup.<timestamp>` and
  links the dotfiles into `~/.config` (see the table below)
- builds `cleamshin-settings`, `cleamshin-files` and `cleamshin-files-gui`
  into `~/.local/bin`
- registers the file manager for directories and updates the desktop database
- writes the fish PATH snippet (`~/.config/fish/conf.d/cleamshin-env.fish`)
- regenerates the theme colors (rofi, kitty, mako, Waybar, hyprlock) and the
  Waybar config

With `--fish-shell` it also sets fish as the login shell. `--tty-autostart`
adds the tty1 autostart and implies `--fish-shell`.

### After installing

- Log out and back in (or run `hyprctl reload`) so Hyprland and the island
  pick up the new config.
- The island starts with the session. To start it by hand:
  `qs -n -c cleamshin &`.
- `SUPER+SHIFT+T` theme picker · `SUPER+A` launcher · `SUPER+P` power menu ·
  `SUPER+SHIFT+comma` settings.

### Updating

```bash
cd ~/cleamshin
git pull
./install.sh --no-reload
```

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
| `gtk/gtk-4.0/settings.ini` | `~/.config/gtk-4.0/settings.ini` |
| `waybar/` | `~/.config/waybar/` (styles linked, `config.jsonc` generated) |
| `fastfetch/config.jsonc` | `~/.config/fastfetch/config.jsonc` |
| `apps/cleamshin-files.desktop` | `~/.local/share/applications/` (generated with an absolute Exec) |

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

Waybar can be switched to a **Windows 11 taskbar** look (Settings → Waybar →
Windows 11 style): it moves to the bottom, uses a Windows-style config and
CSS, and the island automatically steps aside.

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
