// Cleamshin files GUI - a small Dolphin-style file manager.
// Rust + egui (eframe). No KDE/Qt dependencies.

use eframe::egui;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

const ACCENT: egui::Color32 = egui::Color32::from_rgb(0x12, 0x97, 0xf0);
const BG: egui::Color32 = egui::Color32::from_rgb(0x0b, 0x16, 0x26);
const SURFACE: egui::Color32 = egui::Color32::from_rgb(0x12, 0x23, 0x3a);
const FG: egui::Color32 = egui::Color32::from_rgb(0xe8, 0xf4, 0xff);
const MUTED: egui::Color32 = egui::Color32::from_rgb(0x7f, 0xa5, 0xc9);

enum Action {
    Open,
    Edit,
    OpenWith(String),
    Copy,
    Paste,
    Rename,
    Trash,
    Properties,
}

#[derive(Clone)]
struct FileEntry {
    name: String,
    path: PathBuf,
    is_dir: bool,
    size: u64,
}

struct DesktopApp {
    name: String,
    exec: String,
    mime: Vec<String>,
}

struct FilesApp {
    dir: PathBuf,
    entries: Vec<FileEntry>,
    all_entries: Vec<FileEntry>,
    filter: String,
    fade_started: Option<std::time::Instant>,
    selected: Option<usize>,
    back: Vec<PathBuf>,
    forward: Vec<PathBuf>,
    show_hidden: bool,
    grid: bool,
    path_editing: bool,
    path_input: String,
    path_focus_pending: bool,
    rename_target: Option<PathBuf>,
    rename_text: String,
    clipboard: Option<PathBuf>,
    properties_target: Option<PathBuf>,
    dragging: Option<PathBuf>,
    split: bool,
    pane2_dir: PathBuf,
    pane2_entries: Vec<FileEntry>,
    pending_drop: Option<(PathBuf, PathBuf)>,
    pending_drop_pos: egui::Pos2,
    places: Vec<(String, PathBuf)>,
    drives: Vec<(String, PathBuf)>,
}

impl FilesApp {
    fn new(cc: &eframe::CreationContext<'_>, start: PathBuf) -> Self {
        let mut visuals = egui::Visuals::dark();
        visuals.panel_fill = BG;
        visuals.window_fill = SURFACE;
        visuals.extreme_bg_color = SURFACE;
        visuals.override_text_color = Some(FG);
        visuals.widgets.inactive.bg_fill = SURFACE;
        visuals.widgets.inactive.weak_bg_fill = SURFACE;
        visuals.widgets.hovered.bg_fill = egui::Color32::from_rgb(0x1c, 0x33, 0x52);
        visuals.widgets.hovered.weak_bg_fill = egui::Color32::from_rgb(0x1c, 0x33, 0x52);
        visuals.widgets.active.bg_fill = ACCENT;
        visuals.widgets.active.weak_bg_fill = ACCENT;
        visuals.selection.bg_fill = ACCENT;
        visuals.widgets.inactive.rounding = egui::Rounding::same(8.0);
        visuals.widgets.hovered.rounding = egui::Rounding::same(8.0);
        visuals.widgets.active.rounding = egui::Rounding::same(8.0);
        cc.egui_ctx.set_visuals(visuals);
        cc.egui_ctx.style_mut(|style| style.animation_time = 0.18);

        // Use JetBrains Mono when available.
        let mut fonts = egui::FontDefinitions::default();
        if let Ok(data) = fs::read("/usr/share/fonts/TTF/JetBrainsMono-Regular.ttf") {
            fonts.font_data.insert("jetbrains".to_owned(), egui::FontData::from_owned(data));
            fonts.families.entry(egui::FontFamily::Proportional).or_default().insert(0, "jetbrains".to_owned());
            fonts.families.entry(egui::FontFamily::Monospace).or_default().insert(0, "jetbrains".to_owned());
            cc.egui_ctx.set_fonts(fonts);
        }

        let home = PathBuf::from(std::env::var("HOME").unwrap_or_else(|_| "/".into()));
        let mut places = vec![
            ("Home".to_string(), home.clone()),
            ("Desktop".to_string(), home.join("Desktop")),
            ("Documents".to_string(), home.join("Documents")),
            ("Downloads".to_string(), home.join("Downloads")),
            ("Pictures".to_string(), home.join("Pictures")),
            ("Music".to_string(), home.join("Music")),
            ("Videos".to_string(), home.join("Videos")),
            ("Root".to_string(), PathBuf::from("/")),
        ];
        places.retain(|(_, p)| p.is_dir());
        places.push(("Cleamshin".to_string(), home.join(".config/cleamshin")));

        let mut app = Self {
            dir: start.clone(),
            entries: Vec::new(),
            all_entries: Vec::new(),
            filter: String::new(),
            fade_started: None,
            selected: None,
            back: Vec::new(),
            forward: Vec::new(),
            show_hidden: true,
            grid: true,
            path_editing: false,
            path_input: String::new(),
            path_focus_pending: false,
            rename_target: None,
            rename_text: String::new(),
            clipboard: None,
            properties_target: None,
            dragging: None,
            split: false,
            pane2_dir: home.clone(),
            pane2_entries: Vec::new(),
            pending_drop: None,
            pending_drop_pos: egui::Pos2::ZERO,
            places,
            drives: Vec::new(),
        };
        app.refresh();
        app.refresh_pane2();
        app
    }

    // Mounted real filesystems, Windows-Explorer style.
    fn drives() -> Vec<(String, PathBuf)> {
        let mut out: Vec<(String, PathBuf)> = Vec::new();
        let ok_types = [
            "ext4", "ext3", "ext2", "btrfs", "xfs", "f2fs", "vfat", "exfat", "ntfs", "ntfs3",
            "fuseblk", "zfs",
        ];
        if let Ok(mounts) = fs::read_to_string("/proc/mounts") {
            for line in mounts.lines() {
                let f: Vec<&str> = line.split_whitespace().collect();
                if f.len() < 3 || !f[0].starts_with("/dev/") || !ok_types.contains(&f[2]) {
                    continue;
                }
                let mount = PathBuf::from(f[1].replace("\\040", " "));
                if out.iter().any(|(_, m)| *m == mount) {
                    continue;
                }
                let dev = Path::new(f[0])
                    .file_name()
                    .map(|n| n.to_string_lossy().to_string())
                    .unwrap_or_else(|| f[0].to_string());
                let label = if mount == PathBuf::from("/") {
                    format!("{dev}  ·  /")
                } else {
                    format!("{dev}  ·  {}", mount.display())
                };
                out.push((label, mount));
            }
        }
        out.sort_by(|a, b| a.1.cmp(&b.1));
        out
    }

    fn place_row(&mut self, ui: &mut egui::Ui, label: &str, path: &Path, selected: bool) {
        let (rect, resp) = ui.allocate_exact_size(
            egui::vec2(ui.available_width(), 24.0),
            egui::Sense::click(),
        );
        let painter = ui.painter();
        if selected {
            painter.rect_filled(rect, egui::Rounding::same(6.0), ACCENT.linear_multiply(0.22));
        } else if resp.hovered() {
            painter.rect_filled(rect, egui::Rounding::same(6.0), SURFACE);
        }

        let icon = egui::Rect::from_center_size(
            egui::pos2(rect.left() + 12.0, rect.center().y),
            egui::vec2(14.0, 12.0),
        );
        Self::draw_folder(painter, icon, if selected { ACCENT } else { MUTED });

        painter.text(
            egui::pos2(rect.left() + 24.0, rect.center().y),
            egui::Align2::LEFT_CENTER,
            label,
            egui::FontId::proportional(11.0),
            if selected { ACCENT } else { FG },
        );

        if resp.clicked() {
            self.navigate(path.to_path_buf());
        }

        if self.dragging.is_some() && resp.hovered() && ui.input(|i| i.pointer.any_released()) {
            if let Some(src) = self.dragging.take() {
                self.request_drop(src, path.to_path_buf(), ui.ctx());
            }
        }
    }

    fn drive_row(&mut self, ui: &mut egui::Ui, label: &str, mount: &Path) {
        let (rect, resp) = ui.allocate_exact_size(
            egui::vec2(ui.available_width(), 22.0),
            egui::Sense::click(),
        );
        let painter = ui.painter();
        if resp.hovered() {
            painter.rect_filled(rect, egui::Rounding::same(6.0), SURFACE);
        }

        // small drive icon
        let icon = egui::Rect::from_center_size(
            egui::pos2(rect.left() + 12.0, rect.center().y),
            egui::vec2(16.0, 11.0),
        );
        painter.rect_filled(icon, egui::Rounding::same(2.0), MUTED);
        painter.rect_filled(
            egui::Rect::from_min_size(
                egui::pos2(icon.left() + 2.0, icon.top() + 3.0),
                egui::vec2(icon.width() - 4.0, 2.0),
            ),
            egui::Rounding::same(1.0),
            BG,
        );
        painter.circle_filled(
            egui::pos2(icon.right() - 2.5, icon.bottom() - 2.5),
            1.0,
            ACCENT,
        );

        painter.text(
            egui::pos2(rect.left() + 26.0, rect.center().y),
            egui::Align2::LEFT_CENTER,
            label,
            egui::FontId::proportional(11.0),
            FG,
        );

        if resp.clicked() {
            self.navigate(mount.to_path_buf());
        }

        if self.dragging.is_some() && resp.hovered() && ui.input(|i| i.pointer.any_released()) {
            if let Some(src) = self.dragging.take() {
                self.request_drop(src, mount.to_path_buf(), ui.ctx());
            }
        }
    }

    fn refresh(&mut self) {
        // Keep the process working directory and the path field in sync
        // with the folder being browsed.
        let _ = std::env::set_current_dir(&self.dir);
        self.path_input = self.dir.display().to_string();

        let mut list: Vec<FileEntry> = fs::read_dir(&self.dir)
            .into_iter()
            .flatten()
            .flatten()
            .filter_map(|e| {
                let name = e.file_name().to_string_lossy().to_string();
                if !self.show_hidden && name.starts_with('.') {
                    return None;
                }
                let path = e.path();
                let meta = e.metadata().ok();
                let is_dir = meta.as_ref().map(|m| m.is_dir()).unwrap_or(false);
                let size = meta.map(|m| m.len()).unwrap_or(0);
                Some(FileEntry { name, path, is_dir, size })
            })
            .collect();
        list.sort_by(|a, b| {
            b.is_dir
                .cmp(&a.is_dir)
                .then_with(|| a.name.to_lowercase().cmp(&b.name.to_lowercase()))
        });
        self.all_entries = list;
        self.apply_filter();
        self.drives = Self::drives();
    }

    fn with_alpha(c: egui::Color32, a: f32) -> egui::Color32 {
        egui::Color32::from_rgba_unmultiplied(c.r(), c.g(), c.b(), (a.clamp(0.0, 1.0) * 255.0) as u8)
    }

    fn nav_alpha(&mut self, ctx: &egui::Context) -> f32 {
        const DUR: f32 = 0.22;
        match self.fade_started {
            Some(t) => {
                let e = t.elapsed().as_secs_f32();
                if e >= DUR {
                    self.fade_started = None;
                    1.0
                } else {
                    ctx.request_repaint();
                    let k = e / DUR;
                    1.0 - (1.0 - k).powi(3)
                }
            }
            None => 1.0,
        }
    }

    fn apply_filter(&mut self) {
        let needle = self.filter.to_lowercase();
        self.entries = if needle.is_empty() {
            self.all_entries.clone()
        } else {
            self.all_entries
                .iter()
                .filter(|e| e.name.to_lowercase().contains(&needle))
                .cloned()
                .collect()
        };
        self.selected = None;
    }

    fn navigate(&mut self, path: PathBuf) {
        if !path.is_dir() {
            return;
        }
        if self.dir != path {
            self.back.push(self.dir.clone());
            self.forward.clear();
        }
        self.dir = path;
        self.fade_started = Some(std::time::Instant::now());
        self.refresh();
    }

    fn go_back(&mut self) {
        if let Some(prev) = self.back.pop() {
            self.forward.push(self.dir.clone());
            self.dir = prev;
            self.refresh();
        }
    }

    fn go_forward(&mut self) {
        if let Some(next) = self.forward.pop() {
            self.back.push(self.dir.clone());
            self.dir = next;
            self.refresh();
        }
    }

    fn go_up(&mut self) {
        if let Some(parent) = self.dir.parent() {
            let parent = parent.to_path_buf();
            self.navigate(parent);
        }
    }

    fn open(&mut self, index: usize) {
        if let Some(entry) = self.entries.get(index) {
            if entry.is_dir {
                let path = entry.path.clone();
                self.navigate(path);
            } else {
                let path = entry.path.clone();
                if Self::which("xdg-open") {
                    let _ = Command::new("xdg-open").arg(&path).spawn();
                } else if Self::which("gio") {
                    let _ = Command::new("gio").arg("open").arg(&path).spawn();
                } else if let Some(app) = Self::apps_for(&path).first() {
                    Self::launch_exec(&app.exec, &path);
                }
            }
        }
    }

    fn desktop_apps() -> Vec<DesktopApp> {
        let mut dirs = vec![
            PathBuf::from("/usr/share/applications"),
            PathBuf::from("/var/lib/flatpak/exports/share/applications"),
        ];
        if let Some(home) = std::env::var_os("HOME") {
            dirs.push(PathBuf::from(home).join(".local/share/applications"));
        }

        let mut apps = Vec::new();
        for dir in dirs {
            let Ok(read_dir) = fs::read_dir(&dir) else {
                continue;
            };
            for entry in read_dir.flatten() {
                let path = entry.path();
                if path.extension().map(|e| e != "desktop").unwrap_or(true) {
                    continue;
                }
                let Ok(text) = fs::read_to_string(&path) else {
                    continue;
                };

                let mut in_section = false;
                let mut name = String::new();
                let mut exec = String::new();
                let mut mime: Vec<String> = Vec::new();
                let mut nodisplay = false;

                for line in text.lines() {
                    let line = line.trim();
                    if line.starts_with('[') {
                        in_section = line == "[Desktop Entry]";
                        continue;
                    }
                    if !in_section {
                        continue;
                    }
                    if let Some((key, value)) = line.split_once('=') {
                        match key {
                            "Name" => name = value.to_string(),
                            "Exec" => exec = value.to_string(),
                            "MimeType" => {
                                mime = value
                                    .split(';')
                                    .filter(|m| !m.is_empty())
                                    .map(|m| m.to_string())
                                    .collect()
                            }
                            "NoDisplay" => nodisplay = value == "true",
                            _ => {}
                        }
                    }
                }

                if !nodisplay && !name.is_empty() && !exec.is_empty() {
                    apps.push(DesktopApp { name, exec, mime });
                }
            }
        }
        apps
    }

    fn mime_for(path: &Path) -> String {
        Command::new("file")
            .args(["--mime-type", "-b"])
            .arg(path)
            .output()
            .ok()
            .map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string())
            .unwrap_or_default()
    }

    fn apps_for(path: &Path) -> Vec<DesktopApp> {
        let mime = Self::mime_for(path);
        if mime.is_empty() {
            return Vec::new();
        }
        let mut seen: Vec<String> = Vec::new();
        Self::desktop_apps()
            .into_iter()
            .filter(|a| a.mime.iter().any(|m| *m == mime))
            .filter(|a| {
                if seen.contains(&a.name) {
                    false
                } else {
                    seen.push(a.name.clone());
                    true
                }
            })
            .collect()
    }

    fn launch_exec(exec: &str, path: &Path) {
        let tokens: Vec<&str> = exec
            .split_whitespace()
            .filter(|t| !t.starts_with('%'))
            .collect();
        if let Some((prog, args)) = tokens.split_first() {
            let _ = Command::new(prog).args(args).arg(path).spawn();
        }
    }

    fn which(cmd: &str) -> bool {
        std::env::var("PATH")
            .map(|paths| std::env::split_paths(&paths).any(|dir| dir.join(cmd).is_file()))
            .unwrap_or(false)
    }

    fn open_with_apps() -> Vec<(&'static str, &'static str)> {
        [
            ("Text editor", "micro"),
            ("Terminal", "kitty"),
            ("Browser", "firefox"),
            ("Video player", "mpv"),
            ("Image viewer", "imv"),
        ]
        .into_iter()
        .filter(|(_, cmd)| Self::which(cmd))
        .collect()
    }

    fn unique_target(src: &Path, dst_dir: &Path) -> Option<PathBuf> {
        let name = src.file_name()?;
        let mut target = dst_dir.join(name);
        let mut n = 2;
        while target.exists() {
            let mut candidate = name.to_os_string();
            candidate.push(format!(" ({n})"));
            target = dst_dir.join(candidate);
            n += 1;
        }
        Some(target)
    }

    fn copy_into(src: &Path, dst_dir: &Path) {
        let Some(target) = Self::unique_target(src, dst_dir) else {
            return;
        };
        if src.is_dir() {
            let _ = Self::copy_recursive(src, &target);
        } else {
            let _ = fs::copy(src, &target);
        }
    }

    fn link_into(src: &Path, dst_dir: &Path) {
        use std::os::unix::fs::symlink;
        if let Some(target) = Self::unique_target(src, dst_dir) {
            let _ = symlink(src, target);
        }
    }

    fn request_drop(&mut self, src: PathBuf, dst: PathBuf, ctx: &egui::Context) {
        self.pending_drop = Some((src, dst));
        self.pending_drop_pos = ctx
            .input(|i| i.pointer.interact_pos())
            .unwrap_or(egui::Pos2::ZERO)
            + egui::vec2(6.0, 6.0);
    }

    fn refresh_pane2(&mut self) {
        let mut list: Vec<FileEntry> = fs::read_dir(&self.pane2_dir)
            .into_iter()
            .flatten()
            .flatten()
            .filter_map(|e| {
                let name = e.file_name().to_string_lossy().to_string();
                if name.starts_with('.') {
                    return None;
                }
                let path = e.path();
                let meta = e.metadata().ok();
                let is_dir = meta.as_ref().map(|m| m.is_dir()).unwrap_or(false);
                let size = meta.map(|m| m.len()).unwrap_or(0);
                Some(FileEntry { name, path, is_dir, size })
            })
            .collect();
        list.sort_by(|a, b| {
            b.is_dir
                .cmp(&a.is_dir)
                .then_with(|| a.name.to_lowercase().cmp(&b.name.to_lowercase()))
        });
        self.pane2_entries = list;
    }

    fn move_path(src: &Path, dst_dir: &Path) -> std::io::Result<()> {
        let Some(name) = src.file_name() else {
            return Ok(());
        };
        let mut target = dst_dir.join(name);
        let mut n = 2;
        while target.exists() {
            let mut candidate = name.to_os_string();
            candidate.push(format!(" ({n})"));
            target = dst_dir.join(candidate);
            n += 1;
        }
        if fs::rename(src, &target).is_ok() {
            return Ok(());
        }
        // Cross-device: copy then remove.
        if src.is_dir() {
            Self::copy_recursive(src, &target)?;
            fs::remove_dir_all(src)?;
        } else {
            fs::copy(src, &target)?;
            fs::remove_file(src)?;
        }
        Ok(())
    }

    fn copy_recursive(src: &Path, dst: &Path) -> std::io::Result<()> {
        if src.is_dir() {
            fs::create_dir_all(dst)?;
            for entry in fs::read_dir(src)? {
                let entry = entry?;
                Self::copy_recursive(&entry.path(), &dst.join(entry.file_name()))?;
            }
            Ok(())
        } else {
            fs::copy(src, dst).map(|_| ())
        }
    }

    fn modified_string(path: &Path) -> String {
        Command::new("date")
            .arg("-r")
            .arg(path)
            .arg("+%Y-%m-%d %H:%M")
            .output()
            .ok()
            .map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string())
            .filter(|s| !s.is_empty())
            .unwrap_or_else(|| "-".to_string())
    }

    fn copy_path(path: &Path) {
        use std::io::Write;
        if let Ok(mut child) = Command::new("wl-copy").stdin(Stdio::piped()).spawn() {
            if let Some(mut stdin) = child.stdin.take() {
                let _ = stdin.write_all(path.to_string_lossy().as_bytes());
            }
        }
    }

    fn trash(path: &Path) {
        let ok = Command::new("gio")
            .arg("trash")
            .arg(path)
            .status()
            .map(|s| s.success())
            .unwrap_or(false);
        if !ok {
            if path.is_dir() {
                let _ = fs::remove_dir_all(path);
            } else {
                let _ = fs::remove_file(path);
            }
        }
    }

    fn truncate(s: &str, max: usize) -> String {
        if s.chars().count() <= max {
            return s.to_string();
        }
        let mut out: String = s.chars().take(max.saturating_sub(1)).collect();
        out.push('…');
        out
    }

    fn draw_folder(p: &egui::Painter, rect: egui::Rect, color: egui::Color32) {
        let body = egui::Rect::from_min_max(
            egui::pos2(rect.left(), rect.top() + rect.height() * 0.28),
            rect.max,
        );
        p.rect_filled(body, egui::Rounding::same(5.0), color);
        let tab = egui::Rect::from_min_size(
            egui::pos2(rect.left() + 2.0, rect.top() + rect.height() * 0.16),
            egui::vec2(rect.width() * 0.45, rect.height() * 0.3),
        );
        p.rect_filled(
            tab,
            egui::Rounding { nw: 4.0, ne: 4.0, sw: 0.0, se: 0.0 },
            color.linear_multiply(0.85),
        );
    }

    fn draw_file(p: &egui::Painter, rect: egui::Rect, color: egui::Color32) {
        let page = egui::Rect::from_min_max(
            egui::pos2(rect.left() + rect.width() * 0.22, rect.top()),
            egui::pos2(rect.right() - rect.width() * 0.22, rect.bottom()),
        );
        p.rect_filled(page, egui::Rounding::same(3.0), SURFACE);
        p.rect_stroke(page, egui::Rounding::same(3.0), egui::Stroke::new(1.2, color));
        let mut y = page.top() + 7.0;
        while y < page.bottom() - 5.0 {
            p.line_segment(
                [
                    egui::pos2(page.left() + 4.0, y),
                    egui::pos2(page.right() - 4.0, y),
                ],
                egui::Stroke::new(1.0, color.linear_multiply(0.6)),
            );
            y += 4.0;
        }
    }

    fn apply_action(&mut self, action: Action, index: usize) {
        let Some(entry) = self.entries.get(index) else {
            return;
        };
        let path = entry.path.clone();
        let name = entry.name.clone();
        match action {
            Action::Open => self.open(index),
            Action::Edit => self.edit(index),
            Action::OpenWith(exec) => Self::launch_exec(&exec, &path),
            Action::Copy => {
                self.clipboard = Some(path);
                Self::copy_path(&self.clipboard.clone().unwrap());
            }
            Action::Paste => self.paste(),
            Action::Rename => {
                self.rename_target = Some(path);
                self.rename_text = name;
            }
            Action::Trash => {
                Self::trash(&path);
                self.refresh();
            }
            Action::Properties => self.properties_target = Some(path),
        }
    }

    fn edit(&mut self, index: usize) {
        if let Some(entry) = self.entries.get(index) {
            let editor = ["micro", "kate", "gedit", "nano"]
                .into_iter()
                .find(|cmd| Self::which(cmd));
            match editor {
                Some(cmd) => {
                    let _ = Command::new(cmd).arg(&entry.path).spawn();
                }
                None => {
                    let _ = Command::new("xdg-open").arg(&entry.path).spawn();
                }
            }
        }
    }

    fn paste(&mut self) {
        let Some(src) = self.clipboard.clone() else {
            return;
        };
        let Some(name) = src.file_name() else {
            return;
        };
        let mut dst = self.dir.join(name);
        let mut n = 2;
        while dst.exists() {
            let mut candidate = name.to_os_string();
            candidate.push(format!(" ({n})"));
            dst = self.dir.join(candidate);
            n += 1;
        }
        if src.is_dir() {
            let _ = Self::copy_recursive(&src, &dst);
        } else {
            let _ = fs::copy(&src, &dst);
        }
        self.refresh();
    }

    fn second_pane(&mut self, ui: &mut egui::Ui) {
        // Path header doubles as the drop target for the whole pane.
        let header = ui.allocate_exact_size(
            egui::vec2(ui.available_width(), 26.0),
            egui::Sense::click(),
        );
        let painter = ui.painter();
        if header.1.hovered() {
            painter.rect_filled(header.0, egui::Rounding::same(6.0), SURFACE);
        }
        painter.text(
            header.0.left_center() + egui::vec2(8.0, 0.0),
            egui::Align2::LEFT_CENTER,
            self.pane2_dir.display().to_string(),
            egui::FontId::proportional(10.0),
            MUTED,
        );
        if header.1.double_clicked() {
            if let Some(parent) = self.pane2_dir.parent() {
                self.pane2_dir = parent.to_path_buf();
                self.refresh_pane2();
            }
        }
        if self.dragging.is_some() && header.1.hovered() && ui.input(|i| i.pointer.any_released()) {
            if let Some(src) = self.dragging.take() {
                self.request_drop(src, self.pane2_dir.clone(), ui.ctx());
            }
        }

        ui.separator();

        egui::ScrollArea::vertical().show(ui, |ui| {
            let entries = self.pane2_entries.clone();
            for entry in entries.iter() {
                let (rect, resp) = ui.allocate_exact_size(
                    egui::vec2(ui.available_width(), 22.0),
                    egui::Sense::click_and_drag(),
                );

                if resp.drag_started() {
                    self.dragging = Some(entry.path.clone());
                }

                if resp.hovered() {
                    ui.painter().rect_filled(rect, egui::Rounding::same(6.0), SURFACE);
                }
                ui.painter().text(
                    rect.left_center() + egui::vec2(8.0, 0.0),
                    egui::Align2::LEFT_CENTER,
                    format!("{}{}", entry.name, if entry.is_dir { "/" } else { "" }),
                    egui::FontId::proportional(11.0),
                    if entry.is_dir { ACCENT } else { FG },
                );

                if entry.is_dir && self.dragging.is_some() && resp.hovered() {
                    ui.painter().rect_stroke(rect, egui::Rounding::same(6.0), egui::Stroke::new(2.0, ACCENT));
                    if ui.input(|i| i.pointer.any_released()) {
                        if let Some(src) = self.dragging.take() {
                            self.request_drop(src, entry.path.clone(), ui.ctx());
                        }
                    }
                }

                if resp.double_clicked() {
                    if entry.is_dir {
                        self.pane2_dir = entry.path.clone();
                        self.refresh_pane2();
                    } else if Self::which("xdg-open") {
                        let _ = Command::new("xdg-open").arg(&entry.path).spawn();
                    }
                }
            }
        });
    }

    fn grid_view(&mut self, ui: &mut egui::Ui, nav_alpha: f32) {
        let entries = self.entries.clone();
        let tile_w = 96.0;
        let tile_h = 86.0;
        let spacing = 6.0;
        let avail = ui.available_width();
        let cols = (((avail + spacing) / (tile_w + spacing)).floor() as usize).max(1);

        egui::ScrollArea::vertical().show(ui, |ui| {
            let mut ctx_action: Option<(Action, usize)> = None;
            let mut i = 0;
            while i < entries.len() {
                ui.horizontal(|ui| {
                    for j in 0..cols {
                        if i + j >= entries.len() {
                            break;
                        }
                        let idx = i + j;
                        let entry = &entries[idx];
                        let (rect, resp) = ui.allocate_exact_size(
                            egui::vec2(tile_w, tile_h),
                            egui::Sense::click_and_drag(),
                        );

                        if resp.drag_started() {
                            self.dragging = Some(entry.path.clone());
                        }
                        if entry.is_dir && self.dragging.is_some() && resp.hovered() {
                            if ui.input(|i| i.pointer.any_released()) {
                                if let Some(src) = self.dragging.take() {
                                    self.request_drop(src, entry.path.clone(), ui.ctx());
                                }
                            }
                        }
                        let hover_t = ui.ctx().animate_bool(ui.id().with(("gh", idx)), resp.hovered());
                        let sel_t = ui.ctx().animate_bool(ui.id().with(("gs", idx)), self.selected == Some(idx));
                        let painter = ui.painter();

                        if sel_t > 0.01 {
                            ui.scroll_to_rect(rect, None);
                            painter.rect_filled(rect, egui::Rounding::same(10.0), Self::with_alpha(ACCENT, 0.28 * sel_t));
                        }
                        if hover_t > 0.01 {
                            painter.rect_filled(rect, egui::Rounding::same(10.0), Self::with_alpha(SURFACE, 0.9 * hover_t));
                        }
                        if entry.is_dir && self.dragging.is_some() && resp.hovered() {
                            painter.rect_stroke(rect, egui::Rounding::same(10.0), egui::Stroke::new(2.0, ACCENT));
                        }

                        let icon_rect = egui::Rect::from_center_size(
                            egui::pos2(rect.center().x, rect.top() + 32.0),
                            egui::vec2(44.0, 36.0),
                        );
                        if entry.is_dir {
                            Self::draw_folder(painter, icon_rect, ACCENT);
                        } else {
                            Self::draw_file(painter, icon_rect, MUTED);
                        }

                        painter.text(
                            egui::pos2(rect.center().x, rect.bottom() - 13.0),
                            egui::Align2::CENTER_CENTER,
                            Self::truncate(&entry.name, 13),
                            egui::FontId::proportional(10.0),
                            if entry.is_dir { ACCENT } else { FG },
                        );

                        resp.context_menu(|ui| {
                            if ui.button("Open").clicked() {
                                ctx_action = Some((Action::Open, idx));
                                ui.close_menu();
                            }
                            if ui.button("Edit").clicked() {
                                ctx_action = Some((Action::Edit, idx));
                                ui.close_menu();
                            }
                            ui.menu_button("Open with", |ui| {
                                let apps = Self::apps_for(&entry.path);
                                if apps.is_empty() {
                                    ui.label("No application found");
                                }
                                for app in apps {
                                    if ui.button(&app.name).clicked() {
                                        ctx_action = Some((Action::OpenWith(app.exec.clone()), idx));
                                        ui.close_menu();
                                    }
                                }
                            });
                            ui.separator();
                            if ui.button("Copy").clicked() {
                                ctx_action = Some((Action::Copy, idx));
                                ui.close_menu();
                            }
                            if ui.button("Paste").clicked() {
                                ctx_action = Some((Action::Paste, idx));
                                ui.close_menu();
                            }
                            ui.separator();
                            if ui.button("Rename").clicked() {
                                ctx_action = Some((Action::Rename, idx));
                                ui.close_menu();
                            }
                            if ui.button("Move to trash").clicked() {
                                ctx_action = Some((Action::Trash, idx));
                                ui.close_menu();
                            }
                            if ui.button("Properties").clicked() {
                                ctx_action = Some((Action::Properties, idx));
                                ui.close_menu();
                            }
                        });

                        if resp.clicked() {
                            self.selected = Some(idx);
                        }
                        if resp.double_clicked() {
                            self.selected = Some(idx);
                            self.open(idx);
                        }
                    }
                });
                i += cols;
            }

            if let Some((action, idx)) = ctx_action {
                self.apply_action(action, idx);
            }
        });

        if nav_alpha < 1.0 {
            ui.painter()
                .rect_filled(ui.max_rect(), 0.0, Self::with_alpha(BG, 1.0 - nav_alpha));
        }
    }

    fn size_text(size: u64) -> String {
        let mut n = size as f64;
        let units = ["B", "K", "M", "G", "T"];
        let mut i = 0;
        while n >= 1024.0 && i + 1 < units.len() {
            n /= 1024.0;
            i += 1;
        }
        format!("{n:.0}{}", units[i])
    }
}

impl eframe::App for FilesApp {
    fn update(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        let nav_alpha = self.nav_alpha(ctx);

        // Keyboard
        let typing = self.path_editing;
        let (enter, up, back) = ctx.input(|i| {
            (
                i.key_pressed(egui::Key::Enter),
                i.key_pressed(egui::Key::ArrowUp),
                i.key_pressed(egui::Key::Backspace),
            )
        });
        let down = ctx.input(|i| i.key_pressed(egui::Key::ArrowDown));

        if up && !typing {
            let cur = self.selected.unwrap_or(0);
            self.selected = Some(cur.saturating_sub(1));
        }
        if down && !typing {
            let cur = self.selected.map(|s| s + 1).unwrap_or(0);
            if cur < self.entries.len() {
                self.selected = Some(cur);
            }
        }
        if enter && !typing {
            if let Some(sel) = self.selected {
                self.open(sel);
            }
        }
        if ctx.input(|i| i.modifiers.command && i.key_pressed(egui::Key::L)) {
            self.path_editing = true;
            self.path_input = self.dir.display().to_string();
            self.path_focus_pending = true;
        }
        if back && !typing {
            self.go_up();
        }

        let (copy_key, paste_key, f2, del) = ctx.input(|i| {
            (
                i.modifiers.command && i.key_pressed(egui::Key::C),
                i.modifiers.command && i.key_pressed(egui::Key::V),
                i.key_pressed(egui::Key::F2),
                i.key_pressed(egui::Key::Delete),
            )
        });
        if copy_key && !typing {
            if let Some(e) = self.selected.and_then(|i| self.entries.get(i)) {
                self.clipboard = Some(e.path.clone());
            }
        }
        if paste_key && !typing {
            self.paste();
        }
        if f2 && !typing {
            if let Some(e) = self.selected.and_then(|i| self.entries.get(i)) {
                self.rename_target = Some(e.path.clone());
                self.rename_text = e.name.clone();
            }
        }
        if del && !typing {
            if let Some(entry) = self.selected.and_then(|i| self.entries.get(i)) {
                let path = entry.path.clone();
                Self::trash(&path);
                self.refresh();
            }
        }

        // Properties window
        if let Some(target) = self.properties_target.clone() {
            let mut open = true;
            egui::Window::new("Properties")
                .collapsible(false)
                .resizable(false)
                .open(&mut open)
                .show(ctx, |ui| {
                    if let Ok(meta) = fs::metadata(&target) {
                        use std::os::unix::fs::PermissionsExt;
                        ui.label(egui::RichText::new(target.file_name().map(|n| n.to_string_lossy().to_string()).unwrap_or_default()).strong());
                        ui.separator();
                        ui.label(format!("Type: {}", if meta.is_dir() { "Folder" } else { "File" }));
                        ui.label(format!("Location: {}", target.parent().map(|p| p.display().to_string()).unwrap_or_default()));
                        ui.label(format!("Size: {} bytes  ({})", meta.len(), FilesApp::size_text(meta.len())));
                        ui.label(format!("Modified: {}", FilesApp::modified_string(&target)));
                        ui.label(format!("Permissions: {:o}", meta.permissions().mode() & 0o777));
                    } else {
                        ui.label("Item no longer exists.");
                    }
                });
            if !open {
                self.properties_target = None;
            }
        }

        // Rename dialog
        if let Some(target) = self.rename_target.clone() {
            let mut open = true;
            egui::Window::new("Rename")
                .collapsible(false)
                .resizable(false)
                .open(&mut open)
                .show(ctx, |ui| {
                    ui.text_edit_singleline(&mut self.rename_text);
                    ui.horizontal(|ui| {
                        if ui.button("Rename").clicked() {
                            let trimmed = self.rename_text.trim().to_string();
                            if !trimmed.is_empty() {
                                let _ = fs::rename(&target, target.with_file_name(trimmed));
                            }
                            self.rename_target = None;
                            self.refresh();
                        }
                        if ui.button("Cancel").clicked() {
                            self.rename_target = None;
                        }
                    });
                });
            if !open {
                self.rename_target = None;
            }
        }

        // Toolbar
        egui::TopBottomPanel::top("toolbar")
            .frame(egui::Frame::none().fill(SURFACE).inner_margin(egui::Margin::same(8.0)))
            .show(ctx, |ui| {
                ui.horizontal(|ui| {
                    if ui.button("←").on_hover_text("Back").clicked() {
                        self.go_back();
                    }
                    if ui.button("→").on_hover_text("Forward").clicked() {
                        self.go_forward();
                    }
                    if ui.button("↑").on_hover_text("Up").clicked() {
                        self.go_up();
                    }
                    ui.separator();

                    // Breadcrumb
                    let crumbs: Vec<(String, PathBuf)> = {
                        let mut path = PathBuf::from("/");
                        self.dir
                            .components()
                            .skip(1)
                            .map(|comp| {
                                path.push(comp);
                                (comp.as_os_str().to_string_lossy().to_string(), path.clone())
                            })
                            .collect()
                    };
                    if self.path_editing {
                        let resp = ui.add(
                            egui::TextEdit::singleline(&mut self.path_input)
                                .desired_width(420.0)
                                .hint_text("/path/to/directory"),
                        );
                        if self.path_focus_pending {
                            resp.request_focus();
                            self.path_focus_pending = false;
                        }
                        if resp.lost_focus() && ui.input(|i| i.key_pressed(egui::Key::Enter)) {
                            let path = PathBuf::from(self.path_input.trim());
                            if path.is_dir() {
                                self.navigate(path);
                            }
                            self.path_editing = false;
                        }
                        if ui.input(|i| i.key_pressed(egui::Key::Escape)) {
                            self.path_editing = false;
                            self.path_input = self.dir.display().to_string();
                        }
                    } else {
                        ui.horizontal(|ui| {
                            ui.label(egui::RichText::new("/").color(MUTED));
                            for (label, path) in crumbs {
                                if ui
                                    .add(egui::Button::new(egui::RichText::new(label).color(FG)).frame(false))
                                    .clicked()
                                {
                                    self.navigate(path);
                                }
                                ui.label(egui::RichText::new("/").color(MUTED));
                            }
                            if ui.small_button("edit").clicked() {
                                self.path_editing = true;
                                self.path_input = self.dir.display().to_string();
                                self.path_focus_pending = true;
                            }
                        });
                    }

                    ui.separator();
                    let search = ui.add(
                        egui::TextEdit::singleline(&mut self.filter)
                            .hint_text("Search")
                            .desired_width(130.0),
                    );
                    if search.changed() {
                        self.apply_filter();
                    }

                    ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                        let label = if self.show_hidden { "Hidden: on" } else { "Hidden: off" };
                        if ui.button(label).clicked() {
                            self.show_hidden = !self.show_hidden;
                            self.refresh();
                        }
                        if ui.button("⟳").on_hover_text("Refresh").clicked() {
                            self.refresh();
                        }
                        if ui.button(if self.grid { "List" } else { "Grid" }).clicked() {
                            self.grid = !self.grid;
                        }
                        if ui.button(if self.split { "Single" } else { "Split" }).clicked() {
                            self.split = !self.split;
                            if self.split {
                                self.refresh_pane2();
                            }
                        }
                        if ui.button("New folder").clicked() {
                            let mut name = String::from("New Folder");
                            let mut n = 2;
                            while self.dir.join(&name).exists() {
                                name = format!("New Folder ({n})");
                                n += 1;
                            }
                            let _ = fs::create_dir(self.dir.join(&name));
                            self.refresh();
                        }
                    });
                });
            });

        // Places sidebar
        egui::SidePanel::left("places")
            .resizable(true)
            .default_width(180.0)
            .frame(egui::Frame::none().fill(BG).inner_margin(egui::Margin::same(8.0)))
            .show(ctx, |ui| {
                ui.label(egui::RichText::new("PLACES").color(MUTED).size(11.0));
                ui.add_space(4.0);
                let places = self.places.clone();
                for (name, path) in places {
                    let selected = self.dir == path;
                    self.place_row(ui, &name, &path, selected);
                }

                ui.add_space(10.0);
                ui.label(egui::RichText::new("DRIVES").color(MUTED).size(11.0));
                ui.add_space(4.0);
                let drives = self.drives.clone();
                for (label, mount) in drives {
                    self.drive_row(ui, &label, &mount);
                }
            });

        // Status bar
        egui::TopBottomPanel::bottom("status")
            .frame(egui::Frame::none().fill(SURFACE).inner_margin(egui::Margin::same(6.0)))
            .show(ctx, |ui| {
                ui.horizontal(|ui| {
                    let chosen = self.selected.and_then(|i| self.entries.get(i));
                    match chosen {
                        Some(e) => {
                            ui.label(egui::RichText::new(&e.name).color(FG));
                            ui.label(egui::RichText::new(FilesApp::size_text(e.size)).color(MUTED));
                        }
                        None => {
                            ui.label(egui::RichText::new(format!("{} items", self.entries.len())).color(MUTED));
                        }
                    }
                    ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                        ui.label(egui::RichText::new(self.dir.display().to_string()).color(MUTED).size(10.0));
                    });
                });
            });

        if self.split {
            egui::SidePanel::right("split-pane")
                .resizable(true)
                .default_width(320.0)
                .frame(egui::Frame::none().fill(BG).inner_margin(egui::Margin::same(6.0)))
                .show(ctx, |ui| {
                    self.second_pane(ui);
                });
        }

        // File list
        egui::CentralPanel::default()
            .frame(egui::Frame::none().fill(BG).inner_margin(egui::Margin::same(6.0)))
            .show(ctx, |ui| {
                if self.grid {
                    self.grid_view(ui, nav_alpha);
                    return;
                }
                egui::ScrollArea::vertical().show(ui, |ui| {
                    let width = ui.available_width();
                    let entries = self.entries.clone();
                    let mut ctx_action: Option<(Action, usize)> = None;
                    for (i, entry) in entries.iter().enumerate() {
                        let name_color = if entry.is_dir { ACCENT } else { FG };
                        let suffix = if entry.is_dir { "/" } else { "" };
                        let text = format!("{}{}", entry.name, suffix);
                        let size = if entry.is_dir { String::new() } else { FilesApp::size_text(entry.size) };

                        let (rect, resp) = ui.allocate_exact_size(
                            egui::vec2(width, 22.0),
                            egui::Sense::click_and_drag(),
                        );

                        if resp.drag_started() {
                            self.dragging = Some(entry.path.clone());
                        }
                        if entry.is_dir && self.dragging.is_some() && resp.hovered() {
                            if ui.input(|i| i.pointer.any_released()) {
                                if let Some(src) = self.dragging.take() {
                                    self.request_drop(src, entry.path.clone(), ui.ctx());
                                }
                            }
                        }
                        let hover_t = ui.ctx().animate_bool(ui.id().with(("h", i)), resp.hovered());
                        let sel_t = ui.ctx().animate_bool(ui.id().with(("s", i)), self.selected == Some(i));
                        if sel_t > 0.01 {
                            ui.scroll_to_rect(rect, None);
                            ui.painter().rect_filled(rect, egui::Rounding::same(6.0), Self::with_alpha(ACCENT, 0.25 * sel_t));
                        }
                        if hover_t > 0.01 {
                            ui.painter().rect_filled(rect, egui::Rounding::same(6.0), Self::with_alpha(SURFACE, 0.9 * hover_t));
                        }
                        if entry.is_dir && self.dragging.is_some() && resp.hovered() {
                            ui.painter().rect_stroke(rect, egui::Rounding::same(6.0), egui::Stroke::new(2.0, ACCENT));
                        }
                        ui.painter().text(
                            rect.left_center() + egui::vec2(8.0, 0.0),
                            egui::Align2::LEFT_CENTER,
                            &text,
                            egui::FontId::proportional(13.0),
                            name_color,
                        );
                        ui.painter().text(
                            rect.right_center() - egui::vec2(8.0, 0.0),
                            egui::Align2::RIGHT_CENTER,
                            size,
                            egui::FontId::proportional(11.0),
                            MUTED,
                        );

                        resp.context_menu(|ui| {
                            if ui.button("Open").clicked() {
                                ctx_action = Some((Action::Open, i));
                                ui.close_menu();
                            }
                            if ui.button("Edit").clicked() {
                                ctx_action = Some((Action::Edit, i));
                                ui.close_menu();
                            }
                            ui.menu_button("Open with", |ui| {
                                let apps = Self::apps_for(&entry.path);
                                if apps.is_empty() {
                                    ui.label("No application found");
                                }
                                for app in apps {
                                    if ui.button(&app.name).clicked() {
                                        ctx_action = Some((Action::OpenWith(app.exec.clone()), i));
                                        ui.close_menu();
                                    }
                                }
                            });
                            ui.separator();
                            if ui.button("Copy").clicked() {
                                ctx_action = Some((Action::Copy, i));
                                ui.close_menu();
                            }
                            if ui.button("Paste").clicked() {
                                ctx_action = Some((Action::Paste, i));
                                ui.close_menu();
                            }
                            ui.separator();
                            if ui.button("Rename").clicked() {
                                ctx_action = Some((Action::Rename, i));
                                ui.close_menu();
                            }
                            if ui.button("Move to trash").clicked() {
                                ctx_action = Some((Action::Trash, i));
                                ui.close_menu();
                            }
                            if ui.button("Properties").clicked() {
                                ctx_action = Some((Action::Properties, i));
                                ui.close_menu();
                            }
                        });

                        if resp.clicked() {
                            self.selected = Some(i);
                        }
                        if resp.double_clicked() {
                            self.selected = Some(i);
                            self.open(i);
                        }
                    }

                    if let Some((action, i)) = ctx_action {
                        self.apply_action(action, i);
                    }

                    if nav_alpha < 1.0 {
                        ui.painter().rect_filled(
                            ui.max_rect(),
                            0.0,
                            Self::with_alpha(BG, 1.0 - nav_alpha),
                        );
                    }
                });
            });

        // Drop menu (Move / Copy / Link here), like Dolphin.
        if let Some((src, dst)) = self.pending_drop.clone() {
            let pos = self.pending_drop_pos;
            let mut close = false;
            egui::Area::new(egui::Id::new("drop-menu"))
                .fixed_pos(pos)
                .order(egui::Order::Foreground)
                .show(ctx, |ui| {
                    egui::Frame::popup(ui.style()).show(ui, |ui| {
                        ui.set_min_width(180.0);
                        ui.label(
                            egui::RichText::new(
                                src.file_name()
                                    .map(|n| n.to_string_lossy().to_string())
                                    .unwrap_or_default(),
                            )
                            .strong(),
                        );
                        ui.label(
                            egui::RichText::new(format!("into {}", dst.display()))
                                .size(10.0)
                                .color(MUTED),
                        );
                        ui.separator();
                        if ui.button("Move here").clicked() {
                            let _ = Self::move_path(&src, &dst);
                            close = true;
                        }
                        if ui.button("Copy here").clicked() {
                            Self::copy_into(&src, &dst);
                            close = true;
                        }
                        if ui.button("Link here").clicked() {
                            Self::link_into(&src, &dst);
                            close = true;
                        }
                        if ui.button("Cancel").clicked() {
                            close = true;
                        }
                    });
                });
            if close {
                self.pending_drop = None;
                self.refresh();
                self.refresh_pane2();
            }
        }

        // Floating drag label + cleanup.
        if let Some(path) = self.dragging.clone() {
            if let Some(pos) = ctx.input(|i| i.pointer.interact_pos()) {
                let painter = ctx.layer_painter(egui::LayerId::new(
                    egui::Order::Tooltip,
                    egui::Id::new("drag-ghost"),
                ));
                let text = path
                    .file_name()
                    .map(|n| n.to_string_lossy().to_string())
                    .unwrap_or_default();
                let galley = painter.layout_no_wrap(
                    text,
                    egui::FontId::proportional(11.0),
                    FG,
                );
                let rect = egui::Rect::from_min_size(
                    pos + egui::vec2(14.0, 10.0),
                    galley.size() + egui::vec2(12.0, 8.0),
                );
                painter.rect_filled(rect, egui::Rounding::same(6.0), SURFACE);
                painter.rect_stroke(rect, egui::Rounding::same(6.0), egui::Stroke::new(1.0, ACCENT));
                painter.galley(rect.min + egui::vec2(6.0, 4.0), galley, FG);
            }
            ctx.request_repaint();
            if ctx.input(|i| i.pointer.any_released()) {
                self.dragging = None;
            }
        }
    }
}

fn main() -> eframe::Result<()> {
    let mut start = std::env::var("HOME")
        .map(PathBuf::from)
        .unwrap_or_else(|_| PathBuf::from("/"));
    if let Some(arg) = std::env::args().nth(1) {
        let candidate = PathBuf::from(arg.trim_start_matches("file://"));
        if candidate.is_dir() {
            start = candidate;
        }
    }

    let options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default()
            .with_inner_size([1100.0, 720.0])
            .with_title("Cleamshin Files"),
        multisampling: 0,
        depth_buffer: 0,
        stencil_buffer: 0,
        vsync: false,
        ..Default::default()
    };
    eframe::run_native(
        "Cleamshin Files",
        options,
        Box::new(move |cc| Box::new(FilesApp::new(cc, start))),
    )
}
