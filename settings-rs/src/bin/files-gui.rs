// Cleamshin files GUI - a small Dolphin-style file manager.
// Rust + egui (eframe). No KDE/Qt dependencies.

use eframe::egui;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};

// The palette is loaded from the active Cleamshin theme (the same files
// matugen writes), so the file manager matches the rest of the desktop and
// follows theme changes live.
#[derive(Clone, Copy, PartialEq)]
struct Palette {
    accent: egui::Color32,
    bg: egui::Color32,
    surface: egui::Color32,
    card: egui::Color32,
    fg: egui::Color32,
    muted: egui::Color32,
    border: egui::Color32,
    danger: egui::Color32,
}

impl Default for Palette {
    fn default() -> Self {
        Self {
            accent: egui::Color32::from_rgb(0x35, 0x84, 0xe4),
            bg: egui::Color32::from_rgb(0x24, 0x24, 0x24),
            surface: egui::Color32::from_rgb(0x30, 0x30, 0x30),
            card: egui::Color32::from_rgb(0x1e, 0x1e, 0x1e),
            fg: egui::Color32::from_rgb(0xff, 0xff, 0xff),
            muted: egui::Color32::from_rgb(0x9a, 0x9a, 0x9a),
            border: egui::Color32::from_rgb(0x3d, 0x3d, 0x3d),
            danger: egui::Color32::from_rgb(0xff, 0x6e, 0x6e),
        }
    }
}

static PALETTE: std::sync::OnceLock<std::sync::Mutex<Palette>> = std::sync::OnceLock::new();

fn mix(a: egui::Color32, b: egui::Color32, t: f32) -> egui::Color32 {
    let t = t.clamp(0.0, 1.0);
    let lerp = |x: u8, y: u8| (x as f32 + (y as f32 - x as f32) * t) as u8;
    egui::Color32::from_rgb(lerp(a.r(), b.r()), lerp(a.g(), b.g()), lerp(a.b(), b.b()))
}

fn parse_hex(value: &str) -> Option<egui::Color32> {
    let v = value.trim().trim_start_matches('#');
    if v.len() != 6 {
        return None;
    }
    let r = u8::from_str_radix(&v[0..2], 16).ok()?;
    let g = u8::from_str_radix(&v[2..4], 16).ok()?;
    let b = u8::from_str_radix(&v[4..6], 16).ok()?;
    Some(egui::Color32::from_rgb(r, g, b))
}

fn config_root() -> PathBuf {
    if let Ok(xdg) = std::env::var("XDG_CONFIG_HOME") {
        if !xdg.is_empty() {
            return PathBuf::from(xdg).join("cleamshin");
        }
    }
    PathBuf::from(std::env::var("HOME").unwrap_or_else(|_| "/".into())).join(".config/cleamshin")
}

fn theme_palette() -> (String, Palette) {
    let root = config_root();
    let name = fs::read_to_string(root.join("current_theme"))
        .map(|s| s.trim().to_string())
        .unwrap_or_default();

    let mut pal = Palette::default();
    if name.is_empty() {
        return (name, pal);
    }
    let Ok(text) = fs::read_to_string(root.join("hypr/themes").join(format!("{name}.lua"))) else {
        return (name, pal);
    };

    let mut bg_c = pal.bg;
    let mut surface_c = pal.surface;
    let mut fg_c = pal.fg;
    let mut muted_c = pal.muted;
    let mut accent_c = pal.accent;
    let mut danger_c = pal.danger;

    for line in text.lines() {
        let Some((key, value)) = line.split_once('=') else { continue };
        let key = key.trim();
        let Some(start) = value.find('"') else { continue };
        let rest = &value[start + 1..];
        let Some(end) = rest.find('"') else { continue };
        let Some(color) = parse_hex(&rest[..end]) else { continue };
        match key {
            "bg" => bg_c = color,
            "bgAlt" => surface_c = color,
            "fg" => fg_c = color,
            "muted" => muted_c = color,
            "accent" => accent_c = color,
            "danger" => danger_c = color,
            _ => {}
        }
    }

    pal.bg = bg_c;
    pal.surface = surface_c;
    pal.card = surface_c;
    pal.fg = fg_c;
    pal.muted = muted_c;
    pal.accent = accent_c;
    pal.danger = danger_c;
    pal.border = mix(surface_c, fg_c, 0.16);
    (name, pal)
}

fn palette() -> Palette {
    *PALETTE
        .get_or_init(|| std::sync::Mutex::new(theme_palette().1))
        .lock()
        .unwrap_or_else(|e| e.into_inner())
}

fn set_palette(p: Palette) {
    if let Some(lock) = PALETTE.get() {
        if let Ok(mut guard) = lock.lock() {
            *guard = p;
        }
    }
}

fn accent() -> egui::Color32 { palette().accent }
fn bg() -> egui::Color32 { palette().bg }
fn surface() -> egui::Color32 { palette().surface }
fn card() -> egui::Color32 { palette().card }
fn fg() -> egui::Color32 { palette().fg }
fn muted() -> egui::Color32 { palette().muted }
fn border() -> egui::Color32 { palette().border }
fn danger() -> egui::Color32 { palette().danger }



enum Action {
    Open,
    OpenTab,
    OpenPane,
    Edit,
    OpenWith(String),
    Copy,
    CopyPath,
    CopyName,
    Checksum,
    Compress,
    Extract,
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
    modified: Option<std::time::SystemTime>,
}

struct DesktopApp {
    name: String,
    exec: String,
    mime: Vec<String>,
}

#[derive(Clone, Copy)]
enum Icon {
    Back,
    Forward,
    Up,
    Undo,
    Redo,
    Refresh,
    Search,
    Grid,
    List,
    Split,
    NewFolder,
    Hidden,
    Menu,
}

#[derive(Clone)]
enum UndoOp {
    Rename { from: PathBuf, to: PathBuf },
    Move { from: PathBuf, to: PathBuf },
    Copy {
        source: PathBuf,
        created: PathBuf,
        is_link: bool,
    },
    CreateFolder {
        path: PathBuf,
    },
    CreateFile {
        path: PathBuf,
    },
    Trash {
        original: PathBuf,
        trashed: PathBuf,
    },
}

impl UndoOp {
    fn undo(&self) {
        match self {
            UndoOp::Rename { from, to } => {
                let _ = fs::rename(to, from);
            }
            UndoOp::Move { from, to } => FilesApp::move_back(to, from),
            UndoOp::Copy { created, .. } => FilesApp::remove_any(created),
            UndoOp::CreateFolder { path } => {
                let _ = fs::remove_dir(path);
            }
            UndoOp::CreateFile { path } => FilesApp::remove_any(path),
            UndoOp::Trash { original, trashed } => {
                if let Some(parent) = original.parent() {
                    let _ = fs::create_dir_all(parent);
                }
                let _ = fs::rename(trashed, original);
            }
        }
    }

    fn redo(&self) {
        match self {
            UndoOp::Rename { from, to } => {
                let _ = fs::rename(from, to);
            }
            UndoOp::Move { from, to } => {
                if let Some(parent) = to.parent() {
                    let _ = fs::create_dir_all(parent);
                }
                let _ = fs::rename(from, to);
            }
            UndoOp::Copy { source, created, is_link } => {
                if *is_link {
                    use std::os::unix::fs::symlink;
                    let _ = symlink(source, created);
                } else if source.is_dir() {
                    let _ = FilesApp::copy_recursive(source, created);
                } else {
                    let _ = fs::copy(source, created);
                }
            }
            UndoOp::CreateFolder { path } => {
                let _ = fs::create_dir(path);
            }
            UndoOp::CreateFile { path } => {
                let _ = fs::write(path, b"");
            }
            UndoOp::Trash { original, trashed } => {
                let _ = fs::rename(original, trashed);
            }
        }
    }
}

#[derive(Clone, Copy, PartialEq)]
enum SortMode {
    Name,
    Size,
    Modified,
}

impl SortMode {
    fn label(self) -> &'static str {
        match self {
            SortMode::Name => "Name",
            SortMode::Size => "Size",
            SortMode::Modified => "Date",
        }
    }

    fn next(self) -> Self {
        match self {
            SortMode::Name => SortMode::Size,
            SortMode::Size => SortMode::Modified,
            SortMode::Modified => SortMode::Name,
        }
    }
}

#[derive(Clone)]
struct TabState {
    dir: PathBuf,
    back: Vec<PathBuf>,
    forward: Vec<PathBuf>,
    filter: String,
}

struct FilesApp {
    dir: PathBuf,
    entries: Vec<FileEntry>,
    all_entries: Vec<FileEntry>,
    filter: String,
    fade_started: Option<std::time::Instant>,
    selected: Vec<usize>,
    marquee_start: Option<egui::Pos2>,
    marquee_end: egui::Pos2,
    back: Vec<PathBuf>,
    forward: Vec<PathBuf>,
    show_hidden: bool,
    grid: bool,
    path_editing: bool,
    path_input: String,
    path_focus_pending: bool,
    rename_target: Option<PathBuf>,
    rename_text: String,
    clipboard: Vec<PathBuf>,
    properties_target: Option<PathBuf>,
    dragging: Option<PathBuf>,
    split: bool,
    pane2_dir: PathBuf,
    pane2_entries: Vec<FileEntry>,
    pending_drop: Option<(PathBuf, PathBuf)>,
    pending_drop_pos: egui::Pos2,
    places: Vec<(String, PathBuf)>,
    drives: Vec<(String, PathBuf)>,
    undo_stack: Vec<UndoOp>,
    redo_stack: Vec<UndoOp>,
    reveal_started: Option<std::time::Instant>,
    theme_check: std::time::Instant,
    theme_name: String,
    about_open: bool,
    about_started: Option<std::time::Instant>,
    sort: SortMode,
    sort_desc: bool,
    preview: bool,
    sel_anchor: Option<usize>,
    tabs: Vec<TabState>,
    active_tab: usize,
}

impl FilesApp {
    fn new(cc: &eframe::CreationContext<'_>, start: PathBuf) -> Self {
        let (theme_name, pal) = theme_palette();
        set_palette(pal);
        Self::apply_visuals(&cc.egui_ctx, pal);
        cc.egui_ctx.style_mut(|style| {
            style.animation_time = 0.16;
            style.spacing.item_spacing = egui::vec2(8.0, 6.0);
            style.spacing.button_padding = egui::vec2(8.0, 4.0);
            style.spacing.interact_size.y = 26.0;
            style.text_styles.insert(egui::TextStyle::Body, egui::FontId::proportional(12.5));
            style.text_styles.insert(egui::TextStyle::Button, egui::FontId::proportional(12.0));
            style.text_styles.insert(egui::TextStyle::Small, egui::FontId::proportional(10.5));
        });

        // Prefer the Nerd Font (it carries the icon glyphs), then the
        // system's JetBrains Mono / Noto fallbacks.
        let mut fonts = egui::FontDefinitions::default();
        if let Some(data) = Self::system_font(&[
            "JetBrainsMono Nerd Font",
            "JetBrains Mono",
            "Noto Sans Mono",
        ]) {
            fonts.font_data.insert("cleamshin".to_owned(), egui::FontData::from_owned(data));
            fonts
                .families
                .entry(egui::FontFamily::Proportional)
                .or_default()
                .push("cleamshin".to_owned());
            fonts
                .families
                .entry(egui::FontFamily::Monospace)
                .or_default()
                .insert(0, "cleamshin".to_owned());
        }
        cc.egui_ctx.set_fonts(fonts);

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
            selected: Vec::new(),
            marquee_start: None,
            marquee_end: egui::Pos2::ZERO,
            back: Vec::new(),
            forward: Vec::new(),
            show_hidden: true,
            grid: true,
            path_editing: false,
            path_input: String::new(),
            path_focus_pending: false,
            rename_target: None,
            rename_text: String::new(),
            clipboard: Vec::new(),
            properties_target: None,
            dragging: None,
            split: false,
            pane2_dir: home.clone(),
            pane2_entries: Vec::new(),
            pending_drop: None,
            pending_drop_pos: egui::Pos2::ZERO,
            places,
            drives: Vec::new(),
            undo_stack: Vec::new(),
            redo_stack: Vec::new(),
            reveal_started: None,
            theme_check: std::time::Instant::now(),
            theme_name,
            about_open: false,
            about_started: None,
            sort: SortMode::Name,
            sort_desc: false,
            preview: false,
            sel_anchor: None,
            tabs: vec![TabState {
                dir: start,
                back: Vec::new(),
                forward: Vec::new(),
                filter: String::new(),
            }],
            active_tab: 0,
        };
        app.refresh();
        app.refresh_pane2();
        app.reveal_started = Some(std::time::Instant::now());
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
            egui::vec2(ui.available_width(), 30.0),
            egui::Sense::click(),
        );
        let painter = ui.painter();
        if selected {
            painter.rect_filled(rect, egui::Rounding::same(8.0), accent().linear_multiply(0.28));
        } else if resp.hovered() {
            painter.rect_filled(rect, egui::Rounding::same(8.0), Self::with_alpha(fg(), 0.07));
        }

        painter.text(
            egui::pos2(rect.left() + 15.0, rect.center().y),
            egui::Align2::CENTER_CENTER,
            Self::place_glyph(label),
            egui::FontId::proportional(12.0),
            if selected { accent() } else { muted() },
        );

        painter.text(
            egui::pos2(rect.left() + 30.0, rect.center().y),
            egui::Align2::LEFT_CENTER,
            label,
            egui::FontId::proportional(12.0),
            fg(),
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
            egui::vec2(ui.available_width(), 26.0),
            egui::Sense::click(),
        );
        let painter = ui.painter();
        if resp.hovered() {
            painter.rect_filled(rect, egui::Rounding::same(8.0), Self::with_alpha(fg(), 0.07));
        }

        // small drive icon
        let icon = egui::Rect::from_center_size(
            egui::pos2(rect.left() + 12.0, rect.center().y),
            egui::vec2(16.0, 11.0),
        );
        painter.rect_filled(icon, egui::Rounding::same(2.0), muted());
        painter.rect_filled(
            egui::Rect::from_min_size(
                egui::pos2(icon.left() + 2.0, icon.top() + 3.0),
                egui::vec2(icon.width() - 4.0, 2.0),
            ),
            egui::Rounding::same(1.0),
            bg(),
        );
        painter.circle_filled(
            egui::pos2(icon.right() - 2.5, icon.bottom() - 2.5),
            1.0,
            accent(),
        );

        painter.text(
            egui::pos2(rect.left() + 26.0, rect.center().y),
            egui::Align2::LEFT_CENTER,
            label,
            egui::FontId::proportional(11.0),
            fg(),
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
                let modified = meta.as_ref().and_then(|m| m.modified().ok());
                let size = meta.map(|m| m.len()).unwrap_or(0);
                Some(FileEntry { name, path, is_dir, size, modified })
            })
            .collect();
        let sort = self.sort;
        let desc = self.sort_desc;
        list.sort_by(|a, b| {
            let by_dir = b.is_dir.cmp(&a.is_dir);
            if by_dir != std::cmp::Ordering::Equal {
                return by_dir;
            }
            let ord = match sort {
                SortMode::Name => a.name.to_lowercase().cmp(&b.name.to_lowercase()),
                SortMode::Size => a.size.cmp(&b.size),
                SortMode::Modified => a.modified.cmp(&b.modified),
            };
            if desc {
                ord.reverse()
            } else {
                ord
            }
        });
        self.all_entries = list;
        self.apply_filter();
        self.drives = Self::drives();
    }

    fn with_alpha(c: egui::Color32, a: f32) -> egui::Color32 {
        egui::Color32::from_rgba_unmultiplied(c.r(), c.g(), c.b(), (a.clamp(0.0, 1.0) * 255.0) as u8)
    }

    fn ease_out_back(t: f32) -> f32 {
        let c1 = 1.70158_f32;
        let c3 = c1 + 1.0;
        1.0 + c3 * (t - 1.0).powi(3) + c1 * (t - 1.0).powi(2)
    }

    // Staggered, bouncy reveal used when a folder is opened.
    fn item_reveal(&self, ctx: &egui::Context, index: usize, count: usize) -> f32 {
        let Some(start) = self.reveal_started else {
            return 1.0;
        };
        let delay = 0.022 * index as f32;
        let duration = 0.30;
        let elapsed = start.elapsed().as_secs_f32();
        if elapsed < delay + duration + 0.022 * count as f32 {
            ctx.request_repaint();
        }
        let t = ((elapsed - delay) / duration).clamp(0.0, 1.0);
        Self::ease_out_back(t)
    }

    fn apply_visuals(ctx: &egui::Context, pal: Palette) {
        let mut visuals = egui::Visuals::dark();
        visuals.panel_fill = pal.bg;
        visuals.window_fill = pal.card;
        visuals.extreme_bg_color = mix(pal.bg, egui::Color32::BLACK, 0.35);
        visuals.faint_bg_color = pal.surface;
        visuals.override_text_color = Some(pal.fg);
        visuals.window_stroke = egui::Stroke::new(1.0_f32, pal.border);
        visuals.window_rounding = egui::Rounding::same(12.0);
        visuals.menu_rounding = egui::Rounding::same(10.0);
        visuals.widgets.inactive.bg_fill = pal.surface;
        visuals.widgets.inactive.weak_bg_fill = egui::Color32::TRANSPARENT;
        visuals.widgets.inactive.bg_stroke = egui::Stroke::NONE;
        visuals.widgets.hovered.bg_fill = pal.border;
        visuals.widgets.hovered.weak_bg_fill = pal.border;
        visuals.widgets.hovered.bg_stroke = egui::Stroke::NONE;
        visuals.widgets.active.bg_fill = pal.accent;
        visuals.widgets.active.weak_bg_fill = pal.accent;
        visuals.widgets.active.bg_stroke = egui::Stroke::NONE;
        visuals.selection.bg_fill = pal.accent.linear_multiply(0.55);
        visuals.selection.stroke = egui::Stroke::new(1.0_f32, pal.fg);
        visuals.widgets.inactive.rounding = egui::Rounding::same(8.0);
        visuals.widgets.hovered.rounding = egui::Rounding::same(8.0);
        visuals.widgets.active.rounding = egui::Rounding::same(8.0);
        ctx.set_visuals(visuals);
    }

    // First font matching one of the fontconfig patterns.
    fn system_font(patterns: &[&str]) -> Option<Vec<u8>> {
        for pattern in patterns {
            let Ok(out) = Command::new("fc-match")
                .args(["-f", "%{file}", pattern])
                .output()
            else {
                continue;
            };
            if !out.status.success() {
                continue;
            }
            let path = String::from_utf8_lossy(&out.stdout).trim().to_string();
            if path.is_empty() {
                continue;
            }
            if let Ok(data) = fs::read(path) {
                return Some(data);
            }
        }
        None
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
        self.selected.clear();
        self.sel_anchor = None;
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
        self.reveal_started = Some(std::time::Instant::now());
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

    fn select_only(&mut self, index: usize) {
        if index < self.entries.len() {
            self.selected = vec![index];
            self.sel_anchor = Some(index);
        }
    }

    fn toggle_select(&mut self, index: usize) {
        if let Some(pos) = self.selected.iter().position(|i| *i == index) {
            self.selected.remove(pos);
        } else {
            self.selected.push(index);
            self.selected.sort_unstable();
        }
        self.sel_anchor = Some(index);
    }

    fn select_range(&mut self, index: usize) {
        let anchor = self.sel_anchor.unwrap_or(index);
        let (a, b) = if anchor <= index {
            (anchor, index)
        } else {
            (index, anchor)
        };
        self.selected = (a..=b).filter(|i| *i < self.entries.len()).collect();
    }

    fn move_selection(&mut self, delta: isize, extend: bool) {
        if self.entries.is_empty() {
            return;
        }
        let last = self.entries.len() - 1;
        if extend {
            let anchor = self.sel_anchor.unwrap_or(0);
            let edge = if delta > 0 {
                self.selected.last().copied().unwrap_or(anchor) as isize
            } else {
                self.selected.first().copied().unwrap_or(anchor) as isize
            };
            let next = (edge + delta).clamp(0, last as isize) as usize;
            let (a, b) = if anchor <= next {
                (anchor, next)
            } else {
                (next, anchor)
            };
            self.selected = (a..=b).collect();
        } else {
            let cur = self.selected.first().copied().unwrap_or(0) as isize;
            let next = (cur + delta).clamp(0, last as isize) as usize;
            self.select_only(next);
        }
    }

    fn select_all(&mut self) {
        self.selected = (0..self.entries.len()).collect();
        self.sel_anchor = Some(0);
    }

    fn selected_paths(&self) -> Vec<PathBuf> {
        self.selected
            .iter()
            .filter_map(|i| self.entries.get(*i))
            .map(|e| e.path.clone())
            .collect()
    }

    fn stash_tab(&mut self) {
        if let Some(tab) = self.tabs.get_mut(self.active_tab) {
            tab.dir = self.dir.clone();
            tab.back = self.back.clone();
            tab.forward = self.forward.clone();
            tab.filter = self.filter.clone();
        }
    }

    fn load_tab(&mut self, index: usize) {
        let Some(tab) = self.tabs.get(index).cloned() else {
            return;
        };
        self.active_tab = index;
        self.dir = tab.dir;
        self.back = tab.back;
        self.forward = tab.forward;
        self.filter = tab.filter;
        self.selected.clear();
        self.sel_anchor = None;
        self.refresh();
    }

    fn new_tab(&mut self) {
        self.stash_tab();
        self.tabs.push(TabState {
            dir: self.dir.clone(),
            back: Vec::new(),
            forward: Vec::new(),
            filter: String::new(),
        });
        let index = self.tabs.len() - 1;
        self.load_tab(index);
    }

    fn close_tab(&mut self, index: usize) {
        if self.tabs.len() <= 1 {
            return;
        }
        self.stash_tab();
        self.tabs.remove(index);
        let next = index.min(self.tabs.len() - 1);
        self.load_tab(next);
    }

    fn cycle_tab(&mut self, delta: isize) {
        if self.tabs.len() < 2 {
            return;
        }
        self.stash_tab();
        let n = self.tabs.len() as isize;
        let next = ((self.active_tab as isize + delta).rem_euclid(n)) as usize;
        self.load_tab(next);
    }

    fn tab_label(&self, index: usize) -> String {
        let dir = if index == self.active_tab {
            &self.dir
        } else {
            &self.tabs[index].dir
        };
        let label = dir
            .file_name()
            .map(|n| n.to_string_lossy().to_string())
            .unwrap_or_else(|| dir.display().to_string());
        Self::truncate(&label, 18)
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

    fn copy_into(src: &Path, dst_dir: &Path) -> Option<PathBuf> {
        let target = Self::unique_target(src, dst_dir)?;
        let ok = if src.is_dir() {
            Self::copy_recursive(src, &target).is_ok()
        } else {
            fs::copy(src, &target).is_ok()
        };
        ok.then_some(target)
    }

    fn link_into(src: &Path, dst_dir: &Path) -> Option<PathBuf> {
        use std::os::unix::fs::symlink;
        let target = Self::unique_target(src, dst_dir)?;
        symlink(src, &target).ok().map(|_| target)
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
                let modified = meta.as_ref().and_then(|m| m.modified().ok());
                let size = meta.map(|m| m.len()).unwrap_or(0);
                Some(FileEntry { name, path, is_dir, size, modified })
            })
            .collect();
        list.sort_by(|a, b| {
            b.is_dir
                .cmp(&a.is_dir)
                .then_with(|| a.name.to_lowercase().cmp(&b.name.to_lowercase()))
        });
        self.pane2_entries = list;
    }

    fn move_path(src: &Path, dst_dir: &Path) -> std::io::Result<PathBuf> {
        let Some(name) = src.file_name() else {
            return Err(std::io::Error::new(
                std::io::ErrorKind::InvalidInput,
                "no file name",
            ));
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
            return Ok(target);
        }
        // Cross-device: copy then remove.
        if src.is_dir() {
            Self::copy_recursive(src, &target)?;
            fs::remove_dir_all(src)?;
        } else {
            fs::copy(src, &target)?;
            fs::remove_file(src)?;
        }
        Ok(target)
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

    fn copy_text(text: &str) {
        use std::io::Write;
        if let Ok(mut child) = Command::new("wl-copy").stdin(Stdio::piped()).spawn() {
            if let Some(mut stdin) = child.stdin.take() {
                let _ = stdin.write_all(text.as_bytes());
            }
        }
    }

    fn copy_path(path: &Path) {
        Self::copy_text(&path.to_string_lossy());
    }

    fn checksum(path: &Path) {
        if let Ok(out) = Command::new("sha256sum").arg(path).output() {
            if out.status.success() {
                let text = String::from_utf8_lossy(&out.stdout);
                if let Some(hash) = text.split_whitespace().next() {
                    Self::copy_text(hash);
                }
            }
        }
    }

    fn is_archive(path: &Path) -> bool {
        let name = path
            .file_name()
            .map(|n| n.to_string_lossy().to_lowercase())
            .unwrap_or_default();
        [".tar.gz", ".tgz", ".tar.xz", ".tar.zst", ".tar", ".zip"]
            .iter()
            .any(|ext| name.ends_with(ext))
    }

    fn compress(paths: &[PathBuf], dir: &Path) {
        if paths.is_empty() {
            return;
        }
        let stem = if paths.len() == 1 {
            paths[0]
                .file_stem()
                .map(|s| s.to_string_lossy().to_string())
                .unwrap_or_else(|| "archive".to_string())
        } else {
            "archive".to_string()
        };
        let target = Self::unique_target(Path::new(&format!("{stem}.tar.gz")), dir)
            .unwrap_or_else(|| dir.join(format!("{stem}.tar.gz")));

        let mut cmd = Command::new("tar");
        cmd.arg("-czf").arg(&target).arg("-C").arg(dir);
        for path in paths {
            if let Some(name) = path.file_name() {
                cmd.arg(name);
            }
        }
        let _ = cmd.status();
    }

    fn extract(path: &Path, dir: &Path) {
        let name = path
            .file_name()
            .map(|n| n.to_string_lossy().to_lowercase())
            .unwrap_or_default();
        if name.ends_with(".zip") {
            let _ = Command::new("unzip").arg("-o").arg(path).arg("-d").arg(dir).status();
        } else if name.ends_with(".tar.gz") || name.ends_with(".tgz") {
            let _ = Command::new("tar").arg("-xzf").arg(path).arg("-C").arg(dir).status();
        } else if name.ends_with(".tar.xz") {
            let _ = Command::new("tar").arg("-xJf").arg(path).arg("-C").arg(dir).status();
        } else if name.ends_with(".tar.zst") {
            let _ = Command::new("tar").arg("--zstd").arg("-xf").arg(path).arg("-C").arg(dir).status();
        } else {
            let _ = Command::new("tar").arg("-xf").arg(path).arg("-C").arg(dir).status();
        }
    }

    fn remove_any(path: &Path) {
        match fs::symlink_metadata(path) {
            Ok(meta) if meta.file_type().is_symlink() || meta.is_file() => {
                let _ = fs::remove_file(path);
            }
            Ok(meta) if meta.is_dir() => {
                let _ = fs::remove_dir_all(path);
            }
            _ => {}
        }
    }

    fn move_back(from: &Path, to: &Path) {
        if fs::rename(from, to).is_ok() {
            return;
        }
        if from.is_dir() {
            let _ = Self::copy_recursive(from, to);
            let _ = fs::remove_dir_all(from);
        } else {
            let _ = fs::copy(from, to);
            let _ = fs::remove_file(from);
        }
    }

    // Moves the path into the XDG trash and returns the trashed location.
    fn trash(path: &Path) -> Option<PathBuf> {
        let data = std::env::var("XDG_DATA_HOME")
            .map(PathBuf::from)
            .unwrap_or_else(|_| {
                PathBuf::from(std::env::var("HOME").unwrap_or_default()).join(".local/share")
            });
        let files = data.join("Trash/files");
        let info = data.join("Trash/info");
        fs::create_dir_all(&files).ok()?;
        fs::create_dir_all(&info).ok()?;

        let target = Self::unique_target(path, &files)?;
        if fs::rename(path, &target).is_err() {
            if path.is_dir() {
                Self::copy_recursive(path, &target).ok()?;
                fs::remove_dir_all(path).ok()?;
            } else {
                fs::copy(path, &target).ok()?;
                fs::remove_file(path).ok()?;
            }
        }

        let name = target.file_name()?.to_string_lossy().to_string();
        let date = Command::new("date")
            .arg("+%Y-%m-%dT%H:%M:%S")
            .output()
            .ok()
            .map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string())
            .unwrap_or_default();
        let _ = fs::write(
            info.join(format!("{name}.trashinfo")),
            format!("[Trash Info]\nPath={}\nDeletionDate={date}\n", path.display()),
        );
        Some(target)
    }

    fn record(&mut self, op: UndoOp) {
        self.undo_stack.push(op);
        self.redo_stack.clear();
    }

    fn new_folder(&mut self) {
        let mut name = String::from("New Folder");
        let mut n = 2;
        while self.dir.join(&name).exists() {
            name = format!("New Folder ({n})");
            n += 1;
        }
        let path = self.dir.join(&name);
        if fs::create_dir(&path).is_ok() {
            self.record(UndoOp::CreateFolder { path });
        }
        self.refresh();
    }

    fn new_file(&mut self) {
        let mut name = String::from("New File");
        let mut n = 2;
        while self.dir.join(&name).exists() {
            name = format!("New File ({n})");
            n += 1;
        }
        let path = self.dir.join(&name);
        if fs::write(&path, b"").is_ok() {
            self.record(UndoOp::CreateFile { path });
        }
        self.refresh();
    }

    fn open_terminal(dir: &Path) {
        for (term, flag) in [
            ("kitty", "--directory"),
            ("foot", "--working-directory"),
            ("alacritty", "--working-directory"),
            ("xterm", ""),
        ] {
            if !Self::which(term) {
                continue;
            }
            let mut cmd = Command::new(term);
            if !flag.is_empty() {
                cmd.arg(flag);
            }
            let _ = cmd.arg(dir).current_dir(dir).spawn();
            return;
        }
    }

    fn background_menu(&mut self, ui: &mut egui::Ui) {
        if ui.button("New folder").clicked() {
            self.new_folder();
            ui.close_menu();
        }
        if ui.button("New file").clicked() {
            self.new_file();
            ui.close_menu();
        }
        if ui.button("Open terminal here").clicked() {
            Self::open_terminal(&self.dir);
            ui.close_menu();
        }
        ui.separator();
        if ui.button("Paste").clicked() {
            self.paste();
            ui.close_menu();
        }
        if ui.button("Select all").clicked() {
            self.select_all();
            ui.close_menu();
        }
        ui.menu_button("Sort by", |ui| {
            for mode in [SortMode::Name, SortMode::Size, SortMode::Modified] {
                if ui.selectable_label(self.sort == mode, mode.label()).clicked() {
                    self.sort = mode;
                    self.refresh();
                    ui.close_menu();
                }
            }
            if ui
                .button(if self.sort_desc { "Ascending" } else { "Descending" })
                .clicked()
            {
                self.sort_desc = !self.sort_desc;
                self.refresh();
                ui.close_menu();
            }
        });
        if ui.button("New tab").clicked() {
            self.new_tab();
            ui.close_menu();
        }
        if ui.button("Refresh").clicked() {
            self.refresh();
            ui.close_menu();
        }
        ui.separator();
        if ui.button("About Cleamshin Files").clicked() {
            self.open_about();
            ui.close_menu();
        }
    }

    fn open_about(&mut self) {
        self.about_open = true;
        self.about_started = Some(std::time::Instant::now());
    }

    fn draw_app_icon(p: &egui::Painter, rect: egui::Rect, alpha: f32) {
        let a = alpha.clamp(0.0, 1.0);
        p.rect_filled(
            rect,
            egui::Rounding::same(rect.width() * 0.24),
            Self::with_alpha(accent(), a),
        );
        p.rect_filled(
            egui::Rect::from_min_max(
                rect.min,
                egui::pos2(rect.max.x, rect.center().y),
            ),
            egui::Rounding {
                nw: rect.width() * 0.24,
                ne: rect.width() * 0.24,
                sw: 0.0,
                se: 0.0,
            },
            Self::with_alpha(fg(), a * 0.08),
        );

        let folder = egui::Rect::from_center_size(
            rect.center() + egui::vec2(-rect.width() * 0.04, rect.height() * 0.04),
            rect.size() * egui::vec2(0.46, 0.36),
        );
        Self::draw_folder(p, folder, Self::with_alpha(fg(), a));

        let lens = rect.center() + egui::vec2(rect.width() * 0.16, rect.height() * 0.16);
        let radius = rect.width() * 0.11;
        let stroke = egui::Stroke::new(rect.width() * 0.045, Self::with_alpha(accent(), a));
        p.circle_stroke(lens, radius, stroke);
        p.line_segment(
            [
                lens + egui::vec2(radius * 0.7, radius * 0.7),
                lens + egui::vec2(radius * 1.5, radius * 1.5),
            ],
            stroke,
        );
    }

    fn about_window(&mut self, ctx: &egui::Context) {
        let elapsed = self
            .about_started
            .map(|s| s.elapsed().as_secs_f32())
            .unwrap_or(1.0);
        if elapsed < 0.6 {
            ctx.request_repaint();
        }
        let t = (elapsed / 0.42).clamp(0.0, 1.0);
        let bounce = Self::ease_out_back(t);
        let alpha = t;

        let mut open = self.about_open;
        egui::Window::new("About")
            .open(&mut open)
            .collapsible(false)
            .resizable(false)
            .anchor(egui::Align2::CENTER_CENTER, egui::Vec2::ZERO)
            .show(ctx, |ui| {
                ui.set_width(260.0);
                ui.vertical_centered(|ui| {
                    let (rect, _) = ui.allocate_exact_size(
                        egui::vec2(84.0, 84.0),
                        egui::Sense::hover(),
                    );
                    let size = 64.0 * (0.5 + 0.5 * bounce).clamp(0.5, 1.15);
                    Self::draw_app_icon(
                        ui.painter(),
                        egui::Rect::from_center_size(rect.center(), egui::Vec2::splat(size)),
                        alpha,
                    );
                    ui.add_space(4.0);
                    ui.label(
                        egui::RichText::new("Cleamshin Files")
                            .size(18.0)
                            .strong()
                            .color(Self::with_alpha(fg(), alpha)),
                    );
                    ui.label(
                        egui::RichText::new(format!("Version {}", env!("CARGO_PKG_VERSION")))
                            .size(11.0)
                            .color(Self::with_alpha(muted(), alpha)),
                    );
                    ui.add_space(4.0);
                    ui.label(
                        egui::RichText::new("The Cleamshin file manager")
                            .size(10.0)
                            .color(Self::with_alpha(muted(), alpha)),
                    );
                    ui.label(
                        egui::RichText::new("Hyprland · Quickshell · egui")
                            .size(9.0)
                            .color(Self::with_alpha(muted(), alpha)),
                    );
                    ui.add_space(4.0);
                    ui.hyperlink_to("github.com/reinedrowes", "https://github.com/reinedrowes");
                });
            });
        if !open {
            self.about_open = false;
        }
    }

    fn undo(&mut self) {
        if let Some(op) = self.undo_stack.pop() {
            op.undo();
            self.redo_stack.push(op);
            self.refresh();
            if self.split {
                self.refresh_pane2();
            }
        }
    }

    fn redo(&mut self) {
        if let Some(op) = self.redo_stack.pop() {
            op.redo();
            self.undo_stack.push(op);
            self.refresh();
            if self.split {
                self.refresh_pane2();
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

    fn place_glyph(label: &str) -> &'static str {
        match label {
            "Home" => "\u{f015}",
            "Desktop" => "\u{f108}",
            "Documents" => "\u{f02d}",
            "Downloads" => "\u{f019}",
            "Pictures" => "\u{f03e}",
            "Music" => "\u{f001}",
            "Videos" => "\u{f03d}",
            "Root" => "\u{f0a0}",
            "Cleamshin" => "\u{f120}",
            _ => "\u{f07b}",
        }
    }

    fn file_type_color(path: &Path) -> egui::Color32 {
        let ext = path
            .extension()
            .map(|e| e.to_string_lossy().to_lowercase())
            .unwrap_or_default();
        match ext.as_str() {
            "png" | "jpg" | "jpeg" | "webp" | "gif" | "svg" | "bmp" => {
                egui::Color32::from_rgb(0xd9, 0x8a, 0xb0)
            }
            "mp3" | "flac" | "wav" | "ogg" | "m4a" | "opus" => {
                egui::Color32::from_rgb(0xb4, 0x8e, 0xe0)
            }
            "mp4" | "mkv" | "webm" | "mov" | "avi" => egui::Color32::from_rgb(0xe0, 0x6c, 0x75),
            "zip" | "tar" | "gz" | "xz" | "zst" | "7z" | "rar" => {
                egui::Color32::from_rgb(0xf2, 0xa6, 0x5c)
            }
            "rs" | "py" | "js" | "ts" | "c" | "h" | "cpp" | "sh" | "lua" | "qml" | "go" => {
                egui::Color32::from_rgb(0x8f, 0xd1, 0x8a)
            }
            "pdf" => egui::Color32::from_rgb(0xe0, 0x6c, 0x75),
            _ => muted(),
        }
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
        p.rect_filled(page, egui::Rounding::same(3.0), surface());
        p.rect_stroke(page, egui::Rounding::same(3.0), egui::Stroke::new(1.2_f32, color));
        let mut y = page.top() + 7.0;
        while y < page.bottom() - 5.0 {
            p.line_segment(
                [
                    egui::pos2(page.left() + 4.0, y),
                    egui::pos2(page.right() - 4.0, y),
                ],
                egui::Stroke::new(1.0_f32, color.linear_multiply(0.6)),
            );
            y += 4.0;
        }
    }

    fn draw_icon(p: &egui::Painter, rect: egui::Rect, icon: Icon, color: egui::Color32) {
        let c = rect.center();
        let r = rect.width().min(rect.height()) * 0.5;
        let stroke = egui::Stroke::new(1.6_f32, color);

        match icon {
            Icon::Back | Icon::Forward => {
                let dir = if matches!(icon, Icon::Back) { -1.0 } else { 1.0 };
                p.add(egui::Shape::line(
                    vec![
                        c + egui::vec2(-0.28 * r * dir, -0.45 * r),
                        c + egui::vec2(0.24 * r * dir, 0.0),
                        c + egui::vec2(-0.28 * r * dir, 0.45 * r),
                    ],
                    stroke,
                ));
            }
            Icon::Up => {
                p.add(egui::Shape::line(
                    vec![
                        c + egui::vec2(-0.45 * r, 0.28 * r),
                        c + egui::vec2(0.0, -0.24 * r),
                        c + egui::vec2(0.45 * r, 0.28 * r),
                    ],
                    stroke,
                ));
            }
            Icon::Undo | Icon::Redo => {
                let dir = if matches!(icon, Icon::Undo) { -1.0 } else { 1.0 };
                let radius = r * 0.52;
                let pts: Vec<egui::Pos2> = (0..=20)
                    .map(|i| {
                        let a = std::f32::consts::PI * (i as f32 / 20.0);
                        c + egui::vec2(
                            a.cos() * radius * dir,
                            -a.sin() * radius * 0.8 + 0.08 * r,
                        )
                    })
                    .collect();
                let tip = pts[0];
                p.add(egui::Shape::line(pts, stroke));
                p.add(egui::Shape::convex_polygon(
                    vec![
                        tip + egui::vec2(0.0, 0.3 * r),
                        tip + egui::vec2(-0.22 * r, -0.12 * r),
                        tip + egui::vec2(0.22 * r, -0.12 * r),
                    ],
                    color,
                    egui::Stroke::NONE,
                ));
            }
            Icon::Refresh => {
                let radius = r * 0.55;
                let start = -0.6_f32;
                let sweep = std::f32::consts::TAU * 0.78;
                let pts: Vec<egui::Pos2> = (0..=28)
                    .map(|i| {
                        let a = start + sweep * (i as f32 / 28.0);
                        c + egui::vec2(a.cos(), a.sin()) * radius
                    })
                    .collect();
                let tip = pts[0];
                p.add(egui::Shape::line(pts, stroke));
                p.add(egui::Shape::convex_polygon(
                    vec![
                        tip + egui::vec2(0.04 * r, -0.4 * r),
                        tip + egui::vec2(0.42 * r, 0.06 * r),
                        tip + egui::vec2(-0.28 * r, 0.14 * r),
                    ],
                    color,
                    egui::Stroke::NONE,
                ));
            }
            Icon::Search => {
                p.circle_stroke(c + egui::vec2(-0.12 * r, -0.12 * r), 0.42 * r, stroke);
                p.line_segment(
                    [
                        c + egui::vec2(0.18 * r, 0.18 * r),
                        c + egui::vec2(0.55 * r, 0.55 * r),
                    ],
                    stroke,
                );
            }
            Icon::Grid => {
                let s = r * 0.34;
                for (dx, dy) in [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)] {
                    let center = c + egui::vec2(dx * s * 0.95, dy * s * 0.95);
                    p.rect_filled(
                        egui::Rect::from_center_size(center, egui::vec2(s, s)),
                        egui::Rounding::same(1.5),
                        color,
                    );
                }
            }
            Icon::List | Icon::Menu => {
                let half = if matches!(icon, Icon::Menu) { 0.5 } else { 0.45 };
                for i in -1..=1 {
                    let y = c.y + i as f32 * r * 0.36;
                    p.line_segment(
                        [egui::pos2(c.x - half * r, y), egui::pos2(c.x + half * r, y)],
                        stroke,
                    );
                }
            }
            Icon::Split => {
                let box_rect =
                    egui::Rect::from_center_size(c, egui::vec2(r * 1.1, r * 0.95));
                p.rect_stroke(box_rect, egui::Rounding::same(2.5), stroke);
                p.line_segment(
                    [egui::pos2(c.x, box_rect.top()), egui::pos2(c.x, box_rect.bottom())],
                    stroke,
                );
            }
            Icon::NewFolder => {
                let folder = egui::Rect::from_center_size(
                    c + egui::vec2(-0.1 * r, 0.02 * r),
                    egui::vec2(r * 0.95, r * 0.75),
                );
                Self::draw_folder(p, folder, color);
                let plus = c + egui::vec2(0.45 * r, 0.38 * r);
                p.line_segment(
                    [
                        plus + egui::vec2(-0.22 * r, 0.0),
                        plus + egui::vec2(0.22 * r, 0.0),
                    ],
                    stroke,
                );
                p.line_segment(
                    [
                        plus + egui::vec2(0.0, -0.22 * r),
                        plus + egui::vec2(0.0, 0.22 * r),
                    ],
                    stroke,
                );
            }
            Icon::Hidden => {
                p.add(egui::Shape::closed_line(
                    vec![
                        c + egui::vec2(-0.6 * r, 0.0),
                        c + egui::vec2(0.0, -0.4 * r),
                        c + egui::vec2(0.6 * r, 0.0),
                        c + egui::vec2(0.0, 0.4 * r),
                    ],
                    stroke,
                ));
                p.circle_filled(c, 0.15 * r, color);
            }
        }
    }

    fn icon_button(ui: &mut egui::Ui, icon: Icon, tooltip: &str, active: bool) -> bool {
        Self::icon_button_state(ui, icon, tooltip, active, true)
    }

    fn icon_button_state(
        ui: &mut egui::Ui,
        icon: Icon,
        tooltip: &str,
        active: bool,
        enabled: bool,
    ) -> bool {
        let (rect, resp) =
            ui.allocate_exact_size(egui::vec2(30.0, 30.0), egui::Sense::click());
        let circle = egui::Rounding::same(rect.width() / 2.0);
        if active {
            ui.painter()
                .rect_filled(rect, circle, accent().linear_multiply(0.45));
        } else if resp.hovered() && enabled {
            ui.painter().rect_filled(rect, circle, border());
        }
        let color = if !enabled {
            Self::with_alpha(muted(), 0.4)
        } else if active || resp.hovered() {
            fg()
        } else {
            muted()
        };
        Self::draw_icon(ui.painter(), rect.shrink(7.0), icon, color);
        resp.on_hover_text(tooltip).clicked() && enabled
    }

    fn apply_action(&mut self, action: Action, index: usize) {
        let Some(entry) = self.entries.get(index) else {
            return;
        };
        let path = entry.path.clone();
        let name = entry.name.clone();
        match action {
            Action::Open => self.open(index),
            Action::OpenTab => {
                self.new_tab();
                let target = if path.is_dir() {
                    path
                } else {
                    path.parent().map(|p| p.to_path_buf()).unwrap_or_else(|| self.dir.clone())
                };
                self.navigate(target);
            }
            Action::OpenPane => {
                self.split = true;
                self.pane2_dir = if path.is_dir() {
                    path
                } else {
                    path.parent().map(|p| p.to_path_buf()).unwrap_or_else(|| self.dir.clone())
                };
                self.refresh_pane2();
            }
            Action::Edit => self.edit(index),
            Action::OpenWith(exec) => Self::launch_exec(&exec, &path),
            Action::Checksum => Self::checksum(&path),
            Action::Compress => {
                if !self.selected.contains(&index) {
                    self.selected = vec![index];
                }
                let paths = self.selected_paths();
                Self::compress(&paths, &self.dir);
                self.refresh();
            }
            Action::Extract => {
                Self::extract(&path, &self.dir);
                self.refresh();
            }
            Action::Copy => {
                if !self.selected.contains(&index) {
                    self.selected = vec![index];
                    self.sel_anchor = Some(index);
                }
                self.clipboard = self.selected_paths();
                if let Some(first) = self.clipboard.first() {
                    Self::copy_path(first);
                }
            }
            Action::CopyPath => Self::copy_path(&path),
            Action::CopyName => Self::copy_path(Path::new(&name)),
            Action::Paste => self.paste(),
            Action::Rename => {
                self.rename_target = Some(path);
                self.rename_text = name;
            }
            Action::Trash => {
                if let Some(trashed) = Self::trash(&path) {
                    self.record(UndoOp::Trash { original: path, trashed });
                }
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
        let sources = self.clipboard.clone();
        for src in sources {
            let Some(dst) = Self::unique_target(&src, &self.dir) else {
                continue;
            };
            let ok = if src.is_dir() {
                Self::copy_recursive(&src, &dst).is_ok()
            } else {
                fs::copy(&src, &dst).is_ok()
            };
            if ok {
                self.record(UndoOp::Copy { source: src, created: dst, is_link: false });
            }
        }
        self.refresh();
    }

    fn second_pane(&mut self, ui: &mut egui::Ui) {
        // Path header doubles as the drop target for the whole pane.
        let header = ui.allocate_exact_size(
            egui::vec2(ui.available_width(), 30.0),
            egui::Sense::click(),
        );
        let painter = ui.painter();
        painter.rect_filled(header.0, egui::Rounding::same(8.0), card());
        painter.text(
            header.0.left_center() + egui::vec2(10.0, 0.0),
            egui::Align2::LEFT_CENTER,
            self.pane2_dir.display().to_string(),
            egui::FontId::proportional(11.0),
            muted(),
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

        ui.add_space(4.0);

        egui::ScrollArea::vertical().show(ui, |ui| {
            let entries = self.pane2_entries.clone();
            for entry in entries.iter() {
                let (rect, resp) = ui.allocate_exact_size(
                    egui::vec2(ui.available_width(), 28.0),
                    egui::Sense::click_and_drag(),
                );

                if resp.drag_started() {
                    self.dragging = Some(entry.path.clone());
                }

                if resp.hovered() {
                    ui.painter().rect_filled(
                        rect,
                        egui::Rounding::same(8.0),
                        Self::with_alpha(fg(), 0.07),
                    );
                }

                let icon_rect = egui::Rect::from_center_size(
                    egui::pos2(rect.left() + 15.0, rect.center().y),
                    egui::vec2(14.0, 12.0),
                );
                if entry.is_dir {
                    Self::draw_folder(ui.painter(), icon_rect, accent());
                } else {
                    Self::draw_file(
                        ui.painter(),
                        icon_rect,
                        Self::file_type_color(&entry.path),
                    );
                }

                ui.painter().text(
                    rect.left_center() + egui::vec2(30.0, 0.0),
                    egui::Align2::LEFT_CENTER,
                    &entry.name,
                    egui::FontId::proportional(11.5),
                    fg(),
                );

                if entry.is_dir && self.dragging.is_some() && resp.hovered() {
                    ui.painter().rect_stroke(rect, egui::Rounding::same(8.0), egui::Stroke::new(2.0_f32, accent()));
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

    fn preview_pane(&mut self, ui: &mut egui::Ui) {
        let Some(entry) = self.selected.first().and_then(|i| self.entries.get(*i)).cloned()
        else {
            ui.centered_and_justified(|ui| {
                ui.label(egui::RichText::new("Nothing selected").color(muted()));
            });
            return;
        };

        ui.horizontal(|ui| {
            let (rect, _) =
                ui.allocate_exact_size(egui::vec2(30.0, 26.0), egui::Sense::hover());
            if entry.is_dir {
                Self::draw_folder(ui.painter(), rect, accent());
            } else {
                Self::draw_file(
                    ui.painter(),
                    rect,
                    Self::file_type_color(&entry.path),
                );
            }
            ui.vertical(|ui| {
                ui.label(egui::RichText::new(&entry.name).strong());
                ui.label(
                    egui::RichText::new(entry.path.display().to_string())
                        .size(9.5)
                        .color(muted()),
                );
            });
        });
        ui.separator();

        let meta = fs::metadata(&entry.path).ok();
        egui::Grid::new("preview-meta")
            .num_columns(2)
            .spacing([8.0, 4.0])
            .show(ui, |ui| {
                let type_text = if entry.is_dir {
                    "Folder".to_string()
                } else {
                    Self::mime_for(&entry.path)
                };
                let perms = {
                    use std::os::unix::fs::PermissionsExt;
                    meta.as_ref()
                        .map(|m| format!("{:o}", m.permissions().mode() & 0o777))
                        .unwrap_or_default()
                };
                let rows = [
                    ("Type", type_text),
                    (
                        "Size",
                        if entry.is_dir {
                            "-".to_string()
                        } else {
                            format!("{}  ({})", entry.size, Self::size_text(entry.size))
                        },
                    ),
                    ("Modified", Self::modified_string(&entry.path)),
                    ("Permissions", perms),
                ];
                for (key, value) in rows {
                    ui.label(egui::RichText::new(key).color(muted()).size(10.0));
                    ui.label(egui::RichText::new(value).size(10.0));
                    ui.end_row();
                }
            });

        if !entry.is_dir && entry.size < 512 * 1024 {
            if let Ok(text) = fs::read_to_string(&entry.path) {
                ui.separator();
                let preview: String = text.chars().take(4000).collect();
                egui::ScrollArea::vertical().show(ui, |ui| {
                    ui.add(
                        egui::Label::new(
                            egui::RichText::new(preview).monospace().size(10.0),
                        )
                        .wrap(true),
                    );
                });
            }
        }
    }

    fn grid_view(&mut self, ui: &mut egui::Ui, nav_alpha: f32) {
        let entries = self.entries.clone();
        let tile_w = 104.0;
        let tile_h = 96.0;
        let spacing = 6.0;
        let avail = ui.available_width();
        let cols = (((avail + spacing) / (tile_w + spacing)).floor() as usize).max(1);

        egui::ScrollArea::vertical().show(ui, |ui| {
            let mut ctx_action: Option<(Action, usize)> = None;

            // Background interaction for click-to-clear and rubber-band selection.
            let bg_resp = ui.interact(
                ui.available_rect_before_wrap(),
                ui.id().with("marquee-grid"),
                egui::Sense::click_and_drag(),
            );
            if bg_resp.clicked() {
                self.selected.clear();
            }
            if bg_resp.drag_started() {
                if let Some(pos) = ui.input(|i| i.pointer.interact_pos()) {
                    self.marquee_start = Some(pos);
                    self.marquee_end = pos;
                }
            }
            if bg_resp.dragged() {
                if let Some(pos) = ui.input(|i| i.pointer.interact_pos()) {
                    self.marquee_end = pos;
                    ui.ctx().request_repaint();
                }
            }
            let mut tile_rects: Vec<(usize, egui::Rect)> = Vec::new();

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
                        tile_rects.push((idx, rect));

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
                        let sel_t = ui.ctx().animate_bool(ui.id().with(("gs", idx)), self.selected.contains(&idx));
                        let painter = ui.painter();

                        let anim = self.item_reveal(ui.ctx(), idx, entries.len());
                        let alpha = anim.clamp(0.0, 1.0);
                        let icon_scale = (0.55 + 0.45 * anim).clamp(0.55, 1.15);
                        let drop = (1.0 - alpha) * 6.0;

                        if sel_t > 0.01 {
                            ui.scroll_to_rect(rect, None);
                            painter.rect_filled(rect, egui::Rounding::same(12.0), Self::with_alpha(accent(), 0.9 * sel_t * alpha));
                        }
                        if hover_t > 0.01 && sel_t < 0.5 {
                            painter.rect_filled(rect, egui::Rounding::same(12.0), Self::with_alpha(fg(), 0.07 * hover_t * alpha));
                        }
                        if entry.is_dir && self.dragging.is_some() && resp.hovered() {
                            painter.rect_stroke(rect, egui::Rounding::same(12.0), egui::Stroke::new(2.0_f32, accent()));
                        }

                        let icon_rect = egui::Rect::from_center_size(
                            egui::pos2(rect.center().x, rect.top() + 34.0 + drop),
                            egui::vec2(46.0, 40.0) * icon_scale,
                        );
                        let icon_color = if sel_t > 0.5 {
                            fg()
                        } else if entry.is_dir {
                            accent()
                        } else {
                            Self::file_type_color(&entry.path)
                        };
                        if entry.is_dir {
                            Self::draw_folder(painter, icon_rect, Self::with_alpha(icon_color, alpha));
                        } else {
                            Self::draw_file(painter, icon_rect, Self::with_alpha(icon_color, alpha));
                        }

                        painter.text(
                            egui::pos2(rect.center().x, rect.bottom() - 16.0 + drop),
                            egui::Align2::CENTER_CENTER,
                            Self::truncate(&entry.name, 14),
                            egui::FontId::proportional(10.5),
                            Self::with_alpha(fg(), alpha),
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
                            if ui.button("Open in new tab").clicked() {
                                ctx_action = Some((Action::OpenTab, idx));
                                ui.close_menu();
                            }
                            if ui.button("Open in split pane").clicked() {
                                ctx_action = Some((Action::OpenPane, idx));
                                ui.close_menu();
                            }
                            if ui.button("Compress").clicked() {
                                ctx_action = Some((Action::Compress, idx));
                                ui.close_menu();
                            }
                            if Self::is_archive(&entry.path)
                                && ui.button("Extract here").clicked()
                            {
                                ctx_action = Some((Action::Extract, idx));
                                ui.close_menu();
                            }
                            if ui.button("Copy SHA-256").clicked() {
                                ctx_action = Some((Action::Checksum, idx));
                                ui.close_menu();
                            }
                            ui.separator();
                            if ui.button("Copy").clicked() {
                                ctx_action = Some((Action::Copy, idx));
                                ui.close_menu();
                            }
                            if ui.button("Copy path").clicked() {
                                ctx_action = Some((Action::CopyPath, idx));
                                ui.close_menu();
                            }
                            if ui.button("Copy name").clicked() {
                                ctx_action = Some((Action::CopyName, idx));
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
                            if ui
                                .add(egui::Button::new(
                                    egui::RichText::new("Move to trash").color(danger()),
                                ))
                                .clicked()
                            {
                                ctx_action = Some((Action::Trash, idx));
                                ui.close_menu();
                            }
                            if ui.button("Properties").clicked() {
                                ctx_action = Some((Action::Properties, idx));
                                ui.close_menu();
                            }
                        });

                        if resp.clicked() {
                            let (shift, ctrl) =
                                ui.input(|inp| (inp.modifiers.shift, inp.modifiers.command));
                            if shift {
                                self.select_range(idx);
                            } else if ctrl {
                                self.toggle_select(idx);
                            } else {
                                self.select_only(idx);
                            }
                        }
                        if resp.double_clicked() {
                            self.select_only(idx);
                            self.open(idx);
                        }
                    }
                });
                i += cols;
            }

            if let Some((action, idx)) = ctx_action {
                self.apply_action(action, idx);
            }

            let marquee_rect = self
                .marquee_start
                .map(|start| egui::Rect::from_two_pos(start, self.marquee_end));
            if let Some(rect) = marquee_rect {
                ui.painter()
                    .rect_filled(rect, 0.0, Self::with_alpha(accent(), 0.16));
                ui.painter()
                    .rect_stroke(rect, 0.0, egui::Stroke::new(1.0_f32, accent()));
            }
            if bg_resp.drag_stopped() {
                if let Some(rect) = marquee_rect {
                    self.selected = tile_rects
                        .iter()
                        .filter(|(_, r)| r.intersects(rect))
                        .map(|(i, _)| *i)
                        .collect();
                }
                self.marquee_start = None;
            }

            bg_resp.context_menu(|ui| self.background_menu(ui));
        });

        if nav_alpha < 1.0 {
            ui.painter()
                .rect_filled(ui.max_rect(), 0.0, Self::with_alpha(bg(), 1.0 - nav_alpha));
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
        // Follow matugen / theme changes live.
        if self.theme_check.elapsed().as_secs_f32() >= 1.0 {
            self.theme_check = std::time::Instant::now();
            let (name, pal) = theme_palette();
            if name != self.theme_name || pal != palette() {
                self.theme_name = name;
                set_palette(pal);
                Self::apply_visuals(ctx, pal);
            }
        }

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
        let shift = ctx.input(|i| i.modifiers.shift);

        if up && !typing {
            self.move_selection(-1, shift);
        }
        if down && !typing {
            self.move_selection(1, shift);
        }
        if enter && !typing {
            if let Some(sel) = self.selected.first().copied() {
                self.open(sel);
            }
        }
        if !typing && ctx.input(|i| i.modifiers.command && i.key_pressed(egui::Key::A)) {
            self.select_all();
        }
        if !typing && ctx.input(|i| i.key_pressed(egui::Key::Escape)) {
            self.selected.clear();
            self.sel_anchor = None;
        }
        if ctx.input(|i| i.modifiers.command && i.key_pressed(egui::Key::L)) {
            self.path_editing = true;
            self.path_input = self.dir.display().to_string();
            self.path_focus_pending = true;
        }
        if back && !typing {
            self.go_up();
        }

        let undo_key = ctx.input(|i| {
            i.modifiers.command && !i.modifiers.shift && i.key_pressed(egui::Key::Z)
        });
        let redo_key = ctx.input(|i| {
            i.modifiers.command
                && ((i.modifiers.shift && i.key_pressed(egui::Key::Z))
                    || i.key_pressed(egui::Key::Y))
        });
        if undo_key && !typing {
            self.undo();
        }
        if redo_key && !typing {
            self.redo();
        }
        if ctx.input(|i| i.key_pressed(egui::Key::F5)) {
            self.refresh();
            if self.split {
                self.refresh_pane2();
            }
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
            self.clipboard = self.selected_paths();
        }
        if paste_key && !typing {
            self.paste();
        }
        if f2 && !typing {
            if let Some(e) = self.selected.first().and_then(|i| self.entries.get(*i)) {
                self.rename_target = Some(e.path.clone());
                self.rename_text = e.name.clone();
            }
        }
        if del && !typing {
            let paths = self.selected_paths();
            for path in paths {
                if let Some(trashed) = Self::trash(&path) {
                    self.record(UndoOp::Trash {
                        original: path,
                        trashed,
                    });
                }
            }
            self.selected.clear();
            self.sel_anchor = None;
            self.refresh();
        }

        let (new_tab_key, close_tab_key, next_tab_key) = ctx.input(|i| {
            (
                i.modifiers.command && i.key_pressed(egui::Key::T),
                i.modifiers.command && i.key_pressed(egui::Key::W),
                i.modifiers.command && i.key_pressed(egui::Key::Tab),
            )
        });
        if new_tab_key && !typing {
            self.new_tab();
        }
        if close_tab_key && !typing {
            self.close_tab(self.active_tab);
        }
        if next_tab_key && !typing {
            self.cycle_tab(1);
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
                                let to = target.with_file_name(&trimmed);
                                if fs::rename(&target, &to).is_ok() {
                                    self.record(UndoOp::Rename {
                                        from: target.clone(),
                                        to,
                                    });
                                }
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
        // Header bar (GNOME style)
        egui::TopBottomPanel::top("toolbar")
            .frame(
                egui::Frame::none()
                    .fill(surface())
                    .inner_margin(egui::Margin::symmetric(10.0, 8.0)),
            )
            .show(ctx, |ui| {
                // Tabs + view actions
                let mut switch_to = None;
                let mut close_tab = None;
                let mut new_tab = false;
                ui.horizontal(|ui| {
                    for n in 0..self.tabs.len() {
                        let active = n == self.active_tab;
                        let button = egui::Button::new(
                            egui::RichText::new(self.tab_label(n))
                                .size(11.5)
                                .color(if active { fg() } else { muted() }),
                        )
                        .rounding(egui::Rounding::same(14.0))
                        .fill(if active {
                            accent().linear_multiply(0.55)
                        } else {
                            egui::Color32::TRANSPARENT
                        });
                        if ui.add(button).clicked() && !active {
                            switch_to = Some(n);
                        }
                        if self.tabs.len() > 1
                            && ui
                                .add(egui::Button::new("×").frame(false))
                                .on_hover_text("Close tab")
                                .clicked()
                        {
                            close_tab = Some(n);
                        }
                    }
                    if ui
                        .add(
                            egui::Button::new("+")
                                .rounding(egui::Rounding::same(14.0))
                                .min_size(egui::vec2(28.0, 28.0)),
                        )
                        .on_hover_text("New tab (Ctrl+T)")
                        .clicked()
                    {
                        new_tab = true;
                    }

                    if let Some(n) = switch_to {
                        self.stash_tab();
                        self.load_tab(n);
                    }
                    if let Some(n) = close_tab {
                        self.close_tab(n);
                    }
                    if new_tab {
                        self.new_tab();
                    }

                    ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                        if Self::icon_button(ui, Icon::Menu, "Preview", self.preview) {
                            self.preview = !self.preview;
                        }
                        if Self::icon_button(
                            ui,
                            if self.grid { Icon::List } else { Icon::Grid },
                            if self.grid { "List view" } else { "Grid view" },
                            false,
                        ) {
                            self.grid = !self.grid;
                        }
                        if Self::icon_button(ui, Icon::Split, "Split view", self.split) {
                            self.split = !self.split;
                            if self.split {
                                self.refresh_pane2();
                            }
                        }
                        if Self::icon_button(ui, Icon::NewFolder, "New folder", false) {
                            self.new_folder();
                        }
                        if Self::icon_button(
                            ui,
                            Icon::Hidden,
                            "Show hidden files",
                            self.show_hidden,
                        ) {
                            self.show_hidden = !self.show_hidden;
                            self.refresh();
                        }
                        if Self::icon_button(ui, Icon::Refresh, "Refresh (F5)", false) {
                            self.refresh();
                            if self.split {
                                self.refresh_pane2();
                            }
                        }
                        if Self::icon_button_state(
                            ui,
                            Icon::Redo,
                            "Redo (Ctrl+Shift+Z)",
                            false,
                            !self.redo_stack.is_empty(),
                        ) {
                            self.redo();
                        }
                        if Self::icon_button_state(
                            ui,
                            Icon::Undo,
                            "Undo (Ctrl+Z)",
                            false,
                            !self.undo_stack.is_empty(),
                        ) {
                            self.undo();
                        }
                    });
                });

                ui.add_space(4.0);

                // Navigation + path + search
                ui.horizontal(|ui| {
                    if Self::icon_button(ui, Icon::Back, "Back", false) {
                        self.go_back();
                    }
                    if Self::icon_button(ui, Icon::Forward, "Forward", false) {
                        self.go_forward();
                    }
                    if Self::icon_button(ui, Icon::Up, "Up", false) {
                        self.go_up();
                    }

                    ui.add_space(4.0);

                    // Breadcrumb / path bar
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
                    let bar_width = (ui.available_width() - 200.0).max(160.0);
                    egui::Frame::none()
                        .fill(card())
                        .rounding(egui::Rounding::same(8.0))
                        .inner_margin(egui::Margin::symmetric(10.0, 3.0))
                        .show(ui, |ui| {
                            ui.set_width(bar_width);
                            ui.horizontal(|ui| {
                                if self.path_editing {
                                    let resp = ui.add(
                                        egui::TextEdit::singleline(&mut self.path_input)
                                            .frame(false)
                                            .desired_width(f32::INFINITY)
                                            .hint_text("/path/to/directory"),
                                    );
                                    if self.path_focus_pending {
                                        resp.request_focus();
                                        self.path_focus_pending = false;
                                    }
                                    if resp.lost_focus()
                                        && ui.input(|i| i.key_pressed(egui::Key::Enter))
                                    {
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
                                    if ui
                                        .add(
                                            egui::Button::new(
                                                egui::RichText::new("\u{f015}")
                                                    .color(muted())
                                                    .size(12.0),
                                            )
                                            .frame(false),
                                        )
                                        .on_hover_text("Home")
                                        .clicked()
                                    {
                                        if let Some((_, home)) = self.places.first() {
                                            let home = home.clone();
                                            self.navigate(home);
                                        }
                                    }
                                    for (label, path) in crumbs {
                                        ui.label(egui::RichText::new("/").color(muted()));
                                        if ui
                                            .add(
                                                egui::Button::new(
                                                    egui::RichText::new(label).color(fg()),
                                                )
                                                .frame(false),
                                            )
                                            .clicked()
                                        {
                                            self.navigate(path);
                                        }
                                    }
                                    ui.add_space(4.0);
                                    if ui
                                        .add(
                                            egui::Button::new(
                                                egui::RichText::new("\u{f044}")
                                                    .color(muted())
                                                    .size(11.0),
                                            )
                                            .frame(false),
                                        )
                                        .on_hover_text("Edit path (Ctrl+L)")
                                        .clicked()
                                    {
                                        self.path_editing = true;
                                        self.path_input = self.dir.display().to_string();
                                        self.path_focus_pending = true;
                                    }
                                }
                            });
                        });

                    ui.with_layout(
                        egui::Layout::right_to_left(egui::Align::Center),
                        |ui| {
                            let mut search_changed = false;
                            egui::Frame::none()
                                .fill(card())
                                .rounding(egui::Rounding::same(8.0))
                                .inner_margin(egui::Margin::symmetric(8.0, 3.0))
                                .show(ui, |ui| {
                                    ui.horizontal(|ui| {
                                        let (rect, _) = ui.allocate_exact_size(
                                            egui::vec2(14.0, 14.0),
                                            egui::Sense::hover(),
                                        );
                                        Self::draw_icon(
                                            ui.painter(),
                                            rect,
                                            Icon::Search,
                                            muted(),
                                        );
                                        let resp = ui.add(
                                            egui::TextEdit::singleline(&mut self.filter)
                                                .frame(false)
                                                .hint_text("Search")
                                                .desired_width(110.0),
                                        );
                                        search_changed = resp.changed();
                                    });
                                });
                            if search_changed {
                                self.apply_filter();
                            }
                        },
                    );
                });
            });

        // Places sidebar
        egui::SidePanel::left("places")
            .resizable(true)
            .default_width(200.0)
            .frame(egui::Frame::none().fill(surface()).inner_margin(egui::Margin::same(10.0)))
            .show(ctx, |ui| {
                ui.label(egui::RichText::new("Places").color(muted()).size(11.0));
                ui.add_space(6.0);
                let places = self.places.clone();
                for (name, path) in places {
                    let selected = self.dir == path;
                    self.place_row(ui, &name, &path, selected);
                }

                ui.add_space(12.0);
                ui.label(egui::RichText::new("Drives").color(muted()).size(11.0));
                ui.add_space(6.0);
                let drives = self.drives.clone();
                for (label, mount) in drives {
                    self.drive_row(ui, &label, &mount);
                }
            });

        // Status bar
        egui::TopBottomPanel::bottom("status")
            .frame(
                egui::Frame::none()
                    .fill(surface())
                    .inner_margin(egui::Margin::symmetric(12.0, 4.0)),
            )
            .show(ctx, |ui| {
                ui.horizontal(|ui| {
                    let chosen = self.selected.first().and_then(|i| self.entries.get(*i));
                    match chosen {
                        Some(e) => {
                            ui.label(egui::RichText::new(&e.name).color(fg()).size(10.5));
                            ui.label(
                                egui::RichText::new(FilesApp::size_text(e.size))
                                    .color(muted())
                                    .size(10.5),
                            );
                        }
                        None => {
                            ui.label(
                                egui::RichText::new(format!("{} items", self.entries.len()))
                                    .color(muted())
                                    .size(10.5),
                            );
                        }
                    }
                    ui.with_layout(egui::Layout::right_to_left(egui::Align::Center), |ui| {
                        ui.label(
                            egui::RichText::new(self.dir.display().to_string())
                                .color(muted())
                                .size(10.0),
                        );
                        let sort_btn = ui
                            .button(format!(
                                "{} {}",
                                self.sort.label(),
                                if self.sort_desc { "↓" } else { "↑" }
                            ))
                            .on_hover_text("Sort · right-click to reverse");
                        if sort_btn.clicked() {
                            self.sort = self.sort.next();
                            self.refresh();
                        }
                        if sort_btn.secondary_clicked() {
                            self.sort_desc = !self.sort_desc;
                            self.refresh();
                        }
                    });
                });
            });

        if self.split {
            egui::SidePanel::right("split-pane")
                .resizable(true)
                .default_width(320.0)
                .frame(egui::Frame::none().fill(surface()).inner_margin(egui::Margin::same(10.0)))
                .show(ctx, |ui| {
                    self.second_pane(ui);
                });
        }

        if self.preview {
            egui::SidePanel::right("preview-pane")
                .resizable(true)
                .default_width(280.0)
                .frame(egui::Frame::none().fill(surface()).inner_margin(egui::Margin::same(10.0)))
                .show(ctx, |ui| {
                    self.preview_pane(ui);
                });
        }

        // File list
        egui::CentralPanel::default()
            .frame(egui::Frame::none().fill(bg()).inner_margin(egui::Margin::same(8.0)))
            .show(ctx, |ui| {
                if self.grid {
                    self.grid_view(ui, nav_alpha);
                    return;
                }
                egui::ScrollArea::vertical().show(ui, |ui| {
                    let width = ui.available_width();
                    let entries = self.entries.clone();
                    let mut ctx_action: Option<(Action, usize)> = None;

                    // Background interaction for click-to-clear and the
                    // rubber-band selection rectangle.
                    let bg_resp = ui.interact(
                        ui.available_rect_before_wrap(),
                        ui.id().with("marquee-bg"),
                        egui::Sense::click_and_drag(),
                    );
                    if bg_resp.clicked() {
                        self.selected.clear();
                    }
                    if bg_resp.drag_started() {
                        if let Some(pos) = ui.input(|i| i.pointer.interact_pos()) {
                            self.marquee_start = Some(pos);
                            self.marquee_end = pos;
                        }
                    }
                    if bg_resp.dragged() {
                        if let Some(pos) = ui.input(|i| i.pointer.interact_pos()) {
                            self.marquee_end = pos;
                            ui.ctx().request_repaint();
                        }
                    }
                    let mut row_rects: Vec<(usize, egui::Rect)> = Vec::new();

                    for (i, entry) in entries.iter().enumerate() {
                        let suffix = if entry.is_dir { "/" } else { "" };
                        let text = format!("{}{}", entry.name, suffix);
                        let size = if entry.is_dir { String::new() } else { FilesApp::size_text(entry.size) };

                        let (rect, resp) = ui.allocate_exact_size(
                            egui::vec2(width, 30.0),
                            egui::Sense::click_and_drag(),
                        );
                        row_rects.push((i, rect));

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
                        let anim = self.item_reveal(ui.ctx(), i, entries.len());
                        let alpha = anim.clamp(0.0, 1.0);
                        let slide = (1.0 - alpha) * 8.0;
                        let icon_scale = (0.7 + 0.3 * anim).clamp(0.7, 1.1);

                        let hover_t = ui.ctx().animate_bool(ui.id().with(("h", i)), resp.hovered());
                        let sel_t = ui.ctx().animate_bool(ui.id().with(("s", i)), self.selected.contains(&i));
                        if sel_t > 0.01 {
                            ui.scroll_to_rect(rect, None);
                            ui.painter().rect_filled(rect, egui::Rounding::same(8.0), Self::with_alpha(accent(), 0.9 * sel_t * alpha));
                        }
                        if hover_t > 0.01 && sel_t < 0.5 {
                            ui.painter().rect_filled(rect, egui::Rounding::same(8.0), Self::with_alpha(fg(), 0.07 * hover_t * alpha));
                        }
                        if entry.is_dir && self.dragging.is_some() && resp.hovered() {
                            ui.painter().rect_stroke(rect, egui::Rounding::same(8.0), egui::Stroke::new(2.0_f32, accent()));
                        }

                        let icon_rect = egui::Rect::from_center_size(
                            egui::pos2(rect.left() + 16.0 + slide, rect.center().y),
                            egui::vec2(15.0, 13.0) * icon_scale,
                        );
                        let icon_color = if sel_t > 0.5 {
                            fg()
                        } else if entry.is_dir {
                            accent()
                        } else {
                            Self::file_type_color(&entry.path)
                        };
                        if entry.is_dir {
                            Self::draw_folder(ui.painter(), icon_rect, Self::with_alpha(icon_color, alpha));
                        } else {
                            Self::draw_file(ui.painter(), icon_rect, Self::with_alpha(icon_color, alpha));
                        }

                        ui.painter().text(
                            rect.left_center() + egui::vec2(34.0 + slide, 0.0),
                            egui::Align2::LEFT_CENTER,
                            &text,
                            egui::FontId::proportional(12.5),
                            Self::with_alpha(fg(), alpha),
                        );
                        ui.painter().text(
                            rect.right_center() - egui::vec2(10.0, 0.0),
                            egui::Align2::RIGHT_CENTER,
                            size,
                            egui::FontId::proportional(11.0),
                            Self::with_alpha(if sel_t > 0.5 { Self::with_alpha(fg(), 0.8) } else { muted() }, alpha),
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
                            if ui.button("Open in new tab").clicked() {
                                ctx_action = Some((Action::OpenTab, i));
                                ui.close_menu();
                            }
                            if ui.button("Open in split pane").clicked() {
                                ctx_action = Some((Action::OpenPane, i));
                                ui.close_menu();
                            }
                            if ui.button("Compress").clicked() {
                                ctx_action = Some((Action::Compress, i));
                                ui.close_menu();
                            }
                            if Self::is_archive(&entry.path)
                                && ui.button("Extract here").clicked()
                            {
                                ctx_action = Some((Action::Extract, i));
                                ui.close_menu();
                            }
                            if ui.button("Copy SHA-256").clicked() {
                                ctx_action = Some((Action::Checksum, i));
                                ui.close_menu();
                            }
                            ui.separator();
                            if ui.button("Copy").clicked() {
                                ctx_action = Some((Action::Copy, i));
                                ui.close_menu();
                            }
                            if ui.button("Copy path").clicked() {
                                ctx_action = Some((Action::CopyPath, i));
                                ui.close_menu();
                            }
                            if ui.button("Copy name").clicked() {
                                ctx_action = Some((Action::CopyName, i));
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
                            if ui
                                .add(egui::Button::new(
                                    egui::RichText::new("Move to trash").color(danger()),
                                ))
                                .clicked()
                            {
                                ctx_action = Some((Action::Trash, i));
                                ui.close_menu();
                            }
                            if ui.button("Properties").clicked() {
                                ctx_action = Some((Action::Properties, i));
                                ui.close_menu();
                            }
                        });

                        if resp.clicked() {
                            let (shift, ctrl) =
                                ui.input(|inp| (inp.modifiers.shift, inp.modifiers.command));
                            if shift {
                                self.select_range(i);
                            } else if ctrl {
                                self.toggle_select(i);
                            } else {
                                self.select_only(i);
                            }
                        }
                        if resp.double_clicked() {
                            self.select_only(i);
                            self.open(i);
                        }
                    }

                    if let Some((action, i)) = ctx_action {
                        self.apply_action(action, i);
                    }

                    let marquee_rect = self
                        .marquee_start
                        .map(|start| egui::Rect::from_two_pos(start, self.marquee_end));
                    if let Some(rect) = marquee_rect {
                        ui.painter()
                            .rect_filled(rect, 0.0, Self::with_alpha(accent(), 0.16));
                        ui.painter()
                            .rect_stroke(rect, 0.0, egui::Stroke::new(1.0_f32, accent()));
                    }
                    if bg_resp.drag_stopped() {
                        if let Some(rect) = marquee_rect {
                            self.selected = row_rects
                                .iter()
                                .filter(|(_, r)| r.intersects(rect))
                                .map(|(i, _)| *i)
                                .collect();
                        }
                        self.marquee_start = None;
                    }

                    bg_resp.context_menu(|ui| self.background_menu(ui));

                    if nav_alpha < 1.0 {
                        ui.painter().rect_filled(
                            ui.max_rect(),
                            0.0,
                            Self::with_alpha(bg(), 1.0 - nav_alpha),
                        );
                    }
                });
            });

        // Drop menu (Move / Copy / Link here), like Dolphin.
        if let Some((src, dst)) = self.pending_drop.clone() {
            let pos = self.pending_drop_pos;
            let mut close = false;
            let mut undo_op: Option<UndoOp> = None;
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
                                .color(muted()),
                        );
                        ui.separator();
                        if ui.button("Move here").clicked() {
                            if let Ok(target) = Self::move_path(&src, &dst) {
                                undo_op = Some(UndoOp::Move {
                                    from: src.clone(),
                                    to: target,
                                });
                            }
                            close = true;
                        }
                        if ui.button("Copy here").clicked() {
                            if let Some(created) = Self::copy_into(&src, &dst) {
                                undo_op = Some(UndoOp::Copy {
                                    source: src.clone(),
                                    created,
                                    is_link: false,
                                });
                            }
                            close = true;
                        }
                        if ui.button("Link here").clicked() {
                            if let Some(created) = Self::link_into(&src, &dst) {
                                undo_op = Some(UndoOp::Copy {
                                    source: src.clone(),
                                    created,
                                    is_link: true,
                                });
                            }
                            close = true;
                        }
                        if ui.button("Cancel").clicked() {
                            close = true;
                        }
                    });
                });
            if let Some(op) = undo_op {
                self.record(op);
            }
            if close {
                self.pending_drop = None;
                self.refresh();
                self.refresh_pane2();
            }
        }

        if self.about_open {
            self.about_window(ctx);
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
                    fg(),
                );
                let rect = egui::Rect::from_min_size(
                    pos + egui::vec2(14.0, 10.0),
                    galley.size() + egui::vec2(12.0, 8.0),
                );
                painter.rect_filled(rect, egui::Rounding::same(6.0), surface());
                painter.rect_stroke(rect, egui::Rounding::same(6.0), egui::Stroke::new(1.0_f32, accent()));
                painter.galley(rect.min + egui::vec2(6.0, 4.0), galley, fg());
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
            .with_min_inner_size([720.0, 480.0])
            .with_app_id("cleamshin-files")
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
