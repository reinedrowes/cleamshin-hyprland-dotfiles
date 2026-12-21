# Cleamshin

A Fluent-inspired Hyprland setup with a floating **island bar** built in
Quickshell: clock, CPU speed, RAM, workspaces, power button, plus an expandable
**dashboard** and **control center**.

```
        ╭──────────────────────────────────────────────────────────────╮
        │  ▦  ● ● ● ● ●   14:32  CPU 3.20G  RAM 5.1G  ☰  ⏻            │
        ╰──────────────────────────────────────────────────────────────╯
```

## Features

- **Island bar** (Quickshell/QML) - centered, rounded, click-through outside the
  island, with spring-morphing size and animated workspace pills.
- **Four tabs** - Media, Dashboard, Devices and CPU & GPU, plus a control
  center (Wi-Fi/Bluetooth, volume, brightness, theme, power).
- **Built-in wallpaper** - Quickshell draws the active theme's wallpaper, so no
  hyprpaper/swww is required.
- **OSD** - volume/brightness overlay that slides in under the island and fades
  out on its own.
- **Dashboard** - CPU usage sparkline, CPU clock speed, RAM usage, uptime,
  temperature, kernel, battery.
- **Control center** - Wi-Fi/Bluetooth toggles, volume, brightness, theme
  swatches and power actions.
- **5 themes** - Aurora, Blossom, Dusk, Frost, Horizon. Each ships with a
  wallpaper and recolors Hyprland, the island and rofi live.
- **Fluent motion** - `windowsIn`/`windowsOut` use the `slide` style.
- **Rofi grid launcher** that toggles open/closed with `SUPER+D`.
- **Hyprland Lua config** - fully split into `monitors`, `environment`,
  `appearance`, `animations`, `keybinds`, `rules`, `autostart` and `theme`.

## Requirements

- Hyprland **0.55+** (Lua config). Tested on 0.57.2.
- Quickshell (`qs`) 0.3+
- rofi (wayland fork recommended)
- Optional: `hyprlock`,
  `hypridle`, `cliphist` + `wl-clipboard`, `grim` + `slurp`, `brightnessctl`,
  `nmcli`, `bluetoothctl`, Nerd Fonts for rofi icons.

Arch example:

```bash
sudo pacman -S hyprland quickshell rofi-wayland hyprpaper kitty dolphin firefox \
    grim slurp wl-clipboard cliphist brightnessctl hyprlock hypridle
```

## Install

```bash
git clone <your-repo> ~/cleamshin
cd ~/cleamshin
./install.sh
```

The installer links:

| Source                    | Target                                  |
| ------------------------- | --------------------------------------- |
| the repo                  | `~/.config/cleamshin`                    |
| `hypr/hyprland.lua`       | `~/.config/hypr/hyprland.lua`             |
| `quickshell/`             | `~/.config/quickshell/cleamshin`          |
| `rofi/config.rasi`        | `~/.config/rofi/config.rasi`              |

Existing files are backed up with a `.cleamshin-backup.<timestamp>` suffix.
Use `./install.sh --no-reload` to skip reloading Hyprland.

## Themes

Switch from the control center, with `SUPER+SHIFT+T`, or:

```bash
hypr/scripts/theme-set.sh dusk
```

Each theme is a data file in `hypr/themes/<name>.lua`:

```lua
return {
    name = "Dusk",
    wallpaper = "dusk.jpg",
    bg = "#16131f", bgAlt = "#1f1a2b", fg = "#e6e1f5", muted = "#9a93ad",
    accent = "#b48ef7", accent2 = "#7c6ff7", onAccent = "#120d20",
    danger = "#f7768e",
}
```

Drop a wallpaper in `wallpapers/` or point `wallpaper` at an absolute path.
`theme-set.sh` updates `current_theme`, rofi colors, the wallpaper and reloads
Hyprland; the island recolors live.

## Keybinds

| Keys                         | Action                          |
| ---------------------------- | ------------------------------- |
| `SUPER+Return`               | Terminal (kitty)                |
| `SUPER+E`                    | File manager (dolphin)          |
| `SUPER+B`                    | Browser (firefox)               |
| `SUPER+D` / `SUPER+Space`     | Toggle rofi grid launcher       |
| `SUPER+Escape`               | Power menu (rofi)               |
| `SUPER+V`                    | Clipboard history               |
| `SUPER+SHIFT+T`              | Theme picker                    |
| `SUPER+SHIFT+R`              | Restart the island bar          |
| `SUPER+Q`                    | Close window                    |
| `SUPER+SHIFT+Q`              | Exit Hyprland                   |
| `SUPER+F` / `SUPER+SHIFT+F`   | Fullscreen / maximize           |
| `SUPER+SHIFT+Space`          | Toggle floating                 |
| `SUPER+P` / `SUPER+T`         | Pseudo / toggle split           |
| `SUPER+arrows` or `HJKL`      | Focus                           |
| `SUPER+SHIFT+arrows/HJKL`     | Move window                     |
| `SUPER+CTRL+arrows`           | Resize window                   |
| `SUPER+ALT+arrows`           | Swap window                     |
| `SUPER+1..0`                 | Workspace 1-10                  |
| `SUPER+SHIFT+1..0`           | Move window to workspace        |
| `SUPER+S` / `SUPER+SHIFT+S`   | Scratchpad / move to scratchpad |
| `SUPER+CTRL+L`               | Lock screen                     |
| `Print` / `SHIFT+Print`       | Screenshot region / full        |
| `SUPER+Print`                | Save region screenshot          |

## Layout

```
cleamshin/
├── hypr/
│   ├── hyprland.lua     # entry point (requires the modules below)
│   ├── monitors.lua     # monitor layout + scale
│   ├── environment.lua  # env vars
│   ├── appearance.lua   # gaps, rounding, blur, input, gestures
│   ├── animations.lua   # Fluent motion, slide windowsIn/Out
│   ├── keybinds.lua
│   ├── rules.lua        # window / layer rules
│   ├── autostart.lua
│   ├── theme.lua        # loads the active palette
│   ├── themes/*.lua     # 5 palettes
│   ├── scripts/         # theme, wallpaper, power, sysinfo, ...
│   └── legacy-conf/     # old hyprland.conf version (pre-Lua)
├── quickshell/          # island bar
├── rofi/                # grid launcher + themes
├── wallpapers/
├── current_theme
└── install.sh
```

## Island

- **Media** - now playing (MPRIS) and volume.
- **Dashboard** - clock, an overview of CPU, memory, processes, battery, media
  and device.
- **Devices** - hardware identity: manufacturer, model, release/firmware date,
  board, CPU, GPU, memory, kernel.
- **CPU & GPU** - clock speed, usage graph, GPU, uptime, temperature, kernel and
  top processes.
- **Control center** - click the sliders icon or the power button for Wi-Fi,
  Bluetooth, brightness, theme swatches and power actions.
- **Escape** or click the active icon again to collapse.
- Workspace dots: click to switch, the active one grows into a pill.
- Theme swatches trigger a circular ripple transition.

## Notes

- `hypr/legacy-conf/` keeps the old `.conf` configuration for Hyprland builds
  that still read hyprlang. Hyprland 0.57+ uses the Lua config.
- Screenshots need `grim` + `slurp`; clipboard history needs `cliphist` and
  `wl-clipboard`.
- Rofi themes use `rofi/themes/colors.rasi`, regenerated by the theme switcher.
- Kitty and mako colors are regenerated on theme change. Kitty uses `matugen`
  (from the wallpaper) when available, and the theme palette otherwise.
- The wallpaper is drawn by Quickshell itself; `hyprpaper`/`swww`/`swaybg` are
  only used if you prefer them.
