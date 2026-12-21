// Cleamshin files - a small Rust file manager (std only, no crates).
//
// Usage:
//   cleamshin-files [path]          interactive TUI (on a terminal)
//   cleamshin-files [path] --list   plain listing
//
// Keys: j/k or arrows move, Enter opens, h/left goes up, g/G top/bottom,
//       . toggles hidden files, r refreshes, q quits.

use std::env;
use std::fs;
use std::io::{self, IsTerminal, Read, Write};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

struct Entry {
    name: String,
    path: PathBuf,
    is_dir: bool,
}

fn entries(dir: &Path, show_hidden: bool) -> Vec<Entry> {
    let mut list: Vec<Entry> = fs::read_dir(dir)
        .into_iter()
        .flatten()
        .flatten()
        .filter_map(|e| {
            let name = e.file_name().to_string_lossy().to_string();
            if !show_hidden && name.starts_with('.') {
                return None;
            }
            let path = e.path();
            let is_dir = e.file_type().map(|t| t.is_dir()).unwrap_or(false);
            Some(Entry { name, path, is_dir })
        })
        .collect();

    list.sort_by(|a, b| {
        b.is_dir
            .cmp(&a.is_dir)
            .then_with(|| a.name.to_lowercase().cmp(&b.name.to_lowercase()))
    });
    list
}

fn human_size(path: &Path) -> String {
    match fs::metadata(path) {
        Ok(m) if m.is_dir() => "dir".to_string(),
        Ok(m) => {
            let mut n = m.len() as f64;
            let units = ["B", "K", "M", "G", "T"];
            let mut i = 0;
            while n >= 1024.0 && i + 1 < units.len() {
                n /= 1024.0;
                i += 1;
            }
            format!("{n:.0}{}", units[i])
        }
        Err(_) => "-".to_string(),
    }
}

fn print_listing(dir: &Path) {
    let mut list = entries(dir, true);
    list.sort_by(|a, b| a.name.cmp(&b.name));
    println!("{}", dir.display());
    for e in &list {
        let kind = if e.is_dir { "/" } else { " " };
        println!("  {:<6} {}{}", human_size(&e.path), e.name, kind);
    }
}

enum Key {
    Up,
    Down,
    Enter,
    Parent,
    Home,
    End,
    Hidden,
    Refresh,
    Quit,
    None,
}

fn read_key() -> Key {
    let mut buf = [0u8; 8];
    let n = match io::stdin().read(&mut buf) {
        Ok(0) | Err(_) => return Key::Quit,
        Ok(n) => n,
    };
    match buf[0] {
        b'q' => Key::Quit,
        b'j' => Key::Down,
        b'k' => Key::Up,
        b'g' => Key::Home,
        b'G' => Key::End,
        b'.' => Key::Hidden,
        b'r' => Key::Refresh,
        b'h' => Key::Parent,
        b'\r' | b'\n' => Key::Enter,
        0x1b => match (buf.get(1), buf.get(2)) {
            (Some(b'['), Some(b'A')) => Key::Up,
            (Some(b'['), Some(b'B')) => Key::Down,
            (Some(b'['), Some(b'C')) => Key::Enter,
            (Some(b'['), Some(b'D')) => Key::Parent,
            _ => Key::None,
        },
        _ => {
            let _ = n;
            Key::None
        }
    }
}

fn term_size() -> (usize, usize) {
    if let Ok(o) = Command::new("sh")
        .arg("-c")
        .arg("stty size < /dev/tty 2>/dev/null")
        .output()
    {
        let s = String::from_utf8_lossy(&o.stdout);
        let mut it = s.split_whitespace();
        if let (Some(r), Some(c)) = (it.next(), it.next()) {
            if let (Ok(r), Ok(c)) = (r.parse(), c.parse()) {
                return (r, c);
            }
        }
    }
    (24, 80)
}

fn truncate(s: &str, max: usize) -> String {
    if s.chars().count() <= max {
        return s.to_string();
    }
    let mut out: String = s.chars().take(max.saturating_sub(1)).collect();
    out.push('…');
    out
}

fn tui(mut dir: PathBuf) {
    let _ = Command::new("stty")
        .args(["raw", "-echo"])
        .stdin(Stdio::inherit())
        .status();

    let mut out = io::stdout();
    let _ = write!(out, "\x1b[?1049h\x1b[?25l");

    let mut sel = 0usize;
    let mut show_hidden = true;

    'outer: loop {
        let list = entries(&dir, show_hidden);
        if sel >= list.len() {
            sel = list.len().saturating_sub(1);
        }

        let (rows, cols) = term_size();
        let visible = rows.saturating_sub(3).max(1);
        let first = if sel >= visible { sel + 1 - visible } else { 0 };

        let mut frame = String::new();
        frame.push_str("\x1b[2J\x1b[H");
        frame.push_str(&format!("\x1b[1;35m {}\x1b[0m\r\n", truncate(&dir.display().to_string(), cols)));

        for (i, e) in list.iter().enumerate().skip(first).take(visible) {
            let marker = if e.is_dir { "/" } else { " " };
            let line = format!(" {}{}  {}", e.name, marker, human_size(&e.path));
            let line = truncate(&line, cols);
            if i == sel {
                frame.push_str(&format!("\x1b[7m{:<width$}\x1b[0m\r\n", line, width = cols));
            } else {
                frame.push_str(&format!("{line}\r\n"));
            }
        }

        frame.push_str(&format!(
            "\r\n\x1b[2m j/k move  enter open  h back  g/G top/bottom  . hidden  r refresh  q quit \x1b[0m"
        ));
        let _ = write!(out, "{frame}");
        let _ = out.flush();

        match read_key() {
            Key::Quit => break 'outer,
            Key::Up => sel = sel.saturating_sub(1),
            Key::Down => {
                if sel + 1 < list.len() {
                    sel += 1;
                }
            }
            Key::Home => sel = 0,
            Key::End => sel = list.len().saturating_sub(1),
            Key::Hidden => {
                show_hidden = !show_hidden;
                sel = 0;
            }
            Key::Refresh => {}
            Key::Parent => {
                if let Some(parent) = dir.parent() {
                    dir = parent.to_path_buf();
                    sel = 0;
                }
            }
            Key::Enter => {
                if let Some(e) = list.get(sel) {
                    if e.is_dir {
                        dir = e.path.clone();
                        sel = 0;
                    } else {
                        let _ = Command::new("xdg-open").arg(&e.path).spawn();
                    }
                }
            }
            Key::None => {}
        }
    }

    let _ = write!(out, "\x1b[?1049l\x1b[?25h");
    let _ = out.flush();
    let _ = Command::new("stty")
        .arg("sane")
        .stdin(Stdio::inherit())
        .status();
}

fn main() {
    let args: Vec<String> = env::args().skip(1).collect();
    let list_only = args.iter().any(|a| a == "--list" || a == "-l");

    let mut dir = PathBuf::from(
        args.iter()
            .find(|a| !a.starts_with('-'))
            .cloned()
            .unwrap_or_else(|| env::var("HOME").unwrap_or_else(|_| "/".into())),
    );

    if !dir.is_dir() {
        dir = dir
            .parent()
            .map(Path::to_path_buf)
            .unwrap_or_else(|| PathBuf::from("/"));
    }

    if list_only || !io::stdin().is_terminal() {
        print_listing(&dir);
    } else {
        tui(dir);
    }
}
