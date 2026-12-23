# cleamshin-settings (Rust)

The settings engine for Cleamshin, written in Rust (std only, no crates).

It drives the same live state files as the QML settings window:

| File               | Meaning                          |
| ------------------ | -------------------------------- |
| `current_theme`    | active theme                     |
| `island_shape`     | `merged` / `separated`           |
| `island_position`  | `top` / `bottom` / `left` / `right`                 |
| `dock_enabled`     | `1` / `0`                        |
| `current_wallpaper`| manually picked wallpaper        |
| `dock_pins`        | pinned dock apps                 |

## Build

```bash
cargo build --release
install -Dm755 target/release/cleamshin-settings ~/.local/bin/cleamshin-settings
```

## Usage

```bash
cleamshin-settings                          # show current settings
cleamshin-settings themes                   # list themes
cleamshin-settings theme dusk               # switch theme
cleamshin-settings shape separated          # island shape
cleamshin-settings position bottom          # island position
cleamshin-settings dock off                 # hide the dock
cleamshin-settings wallpaper ~/wall.png     # set a wallpaper
cleamshin-settings gui                     # open the QML settings window
```

The graphical settings window stays in QML (it is part of the
Quickshell island); this binary is the scripting/CLI engine and can open
that window with `gui`.


## File manager

Two binaries are included:

- `cleamshin-files` - a TUI file manager (std only):
  `cleamshin-files [path]`, keys `j/k` move, `Enter` open, `h` up,
  `g/G` top/bottom, `.` hidden files, `r` refresh, `q` quit.
  `--list` prints a plain listing.
- `cleamshin-files-gui` - a Dolphin-style GUI built with egui:
  toolbar with back/forward/up and a clickable breadcrumb, places sidebar,
  file list, status bar. Bound to `Win+E`.

```bash
cargo build --release
install -Dm755 target/release/cleamshin-files     ~/.local/bin/cleamshin-files
install -Dm755 target/release/cleamshin-files-gui ~/.local/bin/cleamshin-files-gui
```
