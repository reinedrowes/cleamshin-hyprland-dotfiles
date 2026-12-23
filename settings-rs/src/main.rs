// Cleamshin settings - Rust settings engine.
//
// Controls the same live state files as the QML settings window:
//   current_theme, island_shape, island_position, dock_enabled,
//   dock_pins, current_wallpaper
//
// Build:  cargo build --release
// Run:    ./target/release/cleamshin-settings --help

use std::env;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

const THEME_FILE: &str = "current_theme";
const SHAPE_FILE: &str = "island_shape";
const POSITION_FILE: &str = "island_position";
const SIZE_FILE: &str = "island_size";
const DOCK_FILE: &str = "dock_enabled";
const WALLPAPER_FILE: &str = "current_wallpaper";
const PINS_FILE: &str = "dock_pins";

fn config_dir() -> PathBuf {
    match env::var("XDG_CONFIG_HOME") {
        Ok(xdg) if !xdg.is_empty() => PathBuf::from(xdg).join("cleamshin"),
        _ => {
            let home = env::var("HOME").unwrap_or_default();
            PathBuf::from(home).join(".config").join("cleamshin")
        }
    }
}

fn read_state(name: &str) -> String {
    fs::read_to_string(config_dir().join(name))
        .map(|s| s.trim().to_string())
        .unwrap_or_default()
}

fn write_state(name: &str, value: &str) -> std::io::Result<()> {
    fs::write(config_dir().join(name), format!("{value}\n"))
}

fn script(name: &str) -> String {
    config_dir()
        .join("hypr")
        .join("scripts")
        .join(name)
        .to_string_lossy()
        .to_string()
}

fn spawn(program: &str, args: &[&str]) {
    match Command::new(program)
        .args(args)
        .stdin(Stdio::null())
        .spawn()
    {
        Ok(_) => {}
        Err(e) => eprintln!("failed to run {program}: {e}"),
    }
}

fn themes() -> Vec<String> {
    let dir = config_dir().join("hypr").join("themes");
    let mut names: Vec<String> = fs::read_dir(dir)
        .into_iter()
        .flatten()
        .flatten()
        .filter_map(|e| e.path().file_stem().map(|s| s.to_string_lossy().to_string()))
        .collect();
    names.sort();
    names
}

fn print_status() {
    let theme = read_state(THEME_FILE);
    let shape = read_state(SHAPE_FILE);
    let position = read_state(POSITION_FILE);
    let dock = read_state(DOCK_FILE);
    let wallpaper = read_state(WALLPAPER_FILE);
    let pins = read_state(PINS_FILE);

    println!("cleamshin settings");
    println!("  theme     : {}", if theme.is_empty() { "-" } else { &theme });
    let size = read_state(SIZE_FILE);
    println!(
        "  island    : {} / {} / {}",
        if shape.is_empty() { "merged" } else { &shape },
        if position.is_empty() { "top" } else { &position },
        if size.is_empty() { "normal" } else { &size }
    );
    println!("  dock      : {}", if dock == "0" { "disabled" } else { "enabled" });
    println!(
        "  wallpaper : {}",
        if wallpaper.is_empty() { "(theme default)" } else { &wallpaper }
    );
    if !pins.is_empty() {
        let list: Vec<&str> = pins.split_whitespace().collect();
        println!("  pinned    : {}", list.join(", "));
    }
}

fn usage() {
    println!(
        "\
cleamshin-settings - settings for the Cleamshin dotfiles

USAGE:
    cleamshin-settings [COMMAND] [VALUE]

COMMANDS:
    get | list | status      Show the current settings
    themes                   List installed themes
    theme <name>             Switch theme (aurora, blossom, dusk, frost, horizon)
    shape <merged|separated> Island shape
    position <top|bottom|left|right>  Island position
    size <normal|compact>    Island size
    dock <on|off|toggle>     Show or hide the dock
    wallpaper [path]         Pick a wallpaper, or set one by path
    gui                     Open the QML settings window

Examples:
    cleamshin-settings theme dusk
    cleamshin-settings dock off
    cleamshin-settings wallpaper ~/Pictures/wall.png"
    );
}

fn set_choice(file: &str, value: Option<&str>, allowed: &[&str]) {
    let Some(v) = value else {
        eprintln!("missing value, expected one of: {allowed:?}");
        std::process::exit(2);
    };
    if !allowed.contains(&v) {
        eprintln!("invalid value {v:?}, expected one of: {allowed:?}");
        std::process::exit(1);
    }
    if let Err(e) = write_state(file, v) {
        eprintln!("could not write {file}: {e}");
        std::process::exit(1);
    }
    print_status();
}

fn main() {
    let args: Vec<String> = env::args().skip(1).collect();
    let cmd = args.first().map(String::as_str).unwrap_or("get");
    let value = args.get(1).map(String::as_str);

    match cmd {
        "get" | "list" | "status" => print_status(),

        "themes" => {
            for t in themes() {
                println!("{t}");
            }
        }

        "theme" => {
            let Some(name) = value else {
                eprintln!("usage: cleamshin-settings theme <name>");
                std::process::exit(2);
            };
            if !themes().iter().any(|t| t == name) {
                eprintln!("unknown theme: {name}");
                std::process::exit(1);
            }
            spawn(&script("theme-set.sh"), &[name]);
            println!("theme -> {name}");
        }

        "shape" => set_choice(SHAPE_FILE, value, &["merged", "separated"]),
        "position" => set_choice(POSITION_FILE, value, &["top", "bottom", "left", "right"]),
        "size" => set_choice(SIZE_FILE, value, &["normal", "compact"]),

        "dock" => {
            match value.unwrap_or("toggle") {
                "on" => {
                    let _ = write_state(DOCK_FILE, "1");
                }
                "off" => {
                    let _ = write_state(DOCK_FILE, "0");
                }
                "toggle" => {
                    let cur = read_state(DOCK_FILE);
                    let _ = write_state(DOCK_FILE, if cur == "0" { "1" } else { "0" });
                }
                other => {
                    eprintln!("usage: cleamshin-settings dock <on|off|toggle> (got {other})");
                    std::process::exit(2);
                }
            }
            print_status();
        }

        "wallpaper" => match value {
            Some(path) => {
                let p = Path::new(path);
                if !p.is_file() {
                    eprintln!("no such wallpaper: {path}");
                    std::process::exit(1);
                }
                let abs = fs::canonicalize(p).unwrap_or_else(|_| p.to_path_buf());
                let abs_str = abs.to_string_lossy().to_string();
                let _ = write_state(WALLPAPER_FILE, &abs_str);
                spawn(&script("wallpaper.sh"), &[&abs_str]);
                println!("wallpaper -> {abs_str}");
            }
            None => spawn(&script("wallpaper-menu.sh"), &[]),
        },

        "gui" | "open" => {
            spawn(
                "qs",
                &["ipc", "-c", "cleamshin", "call", "cleamshin", "toggleSettings"],
            );
        }

        "-h" | "--help" | "help" => usage(),

        other => {
            eprintln!("unknown command: {other}\n");
            usage();
            std::process::exit(2);
        }
    }
}
