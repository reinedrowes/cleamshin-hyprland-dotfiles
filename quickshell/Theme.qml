pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Cleamshin palette singleton.
// Reads current_theme + the matching hypr/themes/<name>.lua palette, live.
Item {
    id: root

    readonly property string cfgRoot: {
        const xdg = Quickshell.env("XDG_CONFIG_HOME");
        const home = Quickshell.env("HOME");
        return ((xdg && xdg.length > 0) ? xdg : home + "/.config") + "/cleamshin";
    }

    property string themeName: "aurora"
    property string islandShape: "merged"
    property bool dockEnabled: true
    property string islandPosition: "top"
    property string animationStyle: "slide"
    property string uiMode: "cleamshin"
    property string islandSize: "normal"
    property var pinnedApps: ["kitty", "dolphin", "firefox", "yapfast"]
    property bool dockAutohide: true
    property string dockSize: "normal"
    property bool osdEnabled: true
    property bool clockSeconds: false
    property bool islandAcrylic: true
    property int workspaceCount: 10
    property bool showStats: true
    property string barBackend: "island"
    property bool waybarSeparated: true
    property string waybarFontSize: "normal"
    property string waybarPosition: "top"
    property bool gameMode: false
    property string wallpaperEngine: "awww"

    signal menuToggleRequested()
    signal islandPageRequested(string page)

    function requestMenuToggle() {
        menuToggleRequested();
    }

    function requestIslandPage(page) {
        islandPageRequested(page);
    }
    property string themeLabel: "Aurora"
    property string wallpaper: "aurora.jpg"
    property string wallpaperOverride: ""

    readonly property string activeWallpaper: {
        if (wallpaperOverride.length === 0)
            return wallpaper;
        if (wallpaperOverride.startsWith("/"))
            return wallpaperOverride;
        return cfgRoot + "/wallpapers/" + wallpaperOverride;
    }

    property color bg: "#1a1f2b"
    property color bgAlt: "#232833"
    property color fg: "#e6edf7"
    property color muted: "#9aa5b5"
    property color accent: "#7aa2f7"
    property color accent2: "#89dceb"
    property color accentText: "#10141d"
    property color danger: "#f7768e"

    // Derived roles
    readonly property color surface: Qt.rgba(bg.r, bg.g, bg.b, islandAcrylic ? 0.9 : 1.0)
    readonly property color hover: Qt.rgba(fg.r, fg.g, fg.b, 0.08)
    readonly property color pressed: Qt.rgba(fg.r, fg.g, fg.b, 0.14)
    readonly property color border: Qt.rgba(fg.r, fg.g, fg.b, 0.12)
    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, 0.18)
    readonly property color dangerSoft: Qt.rgba(danger.r, danger.g, danger.b, 0.18)
    readonly property color track: Qt.rgba(fg.r, fg.g, fg.b, 0.14)

    readonly property int radius: 20
    readonly property int radiusSm: 10
    readonly property string fontFamily: "JetBrains Mono"

    readonly property var accents: ({
        aurora: "#a1cafd",
        blossom: "#d7bbfb",
        dusk: "#ffb2bd",
        horizon: "#c5c0ff",
        frost: "#006874",
        palms: "#add28e",
        mist: "#b7c4ff",
        moonlit: "#95d5a7",
        sakura: "#c8bfff",
        phlox: "#ffb1c7",
        velvet: "#bdc2ff",
        retro: "#deb8f7",
    })
    readonly property var themeNames: ["aurora", "blossom", "dusk", "frost", "horizon", "palms", "mist", "moonlit", "sakura", "phlox", "velvet", "retro"]


    FileView {
        id: themeState
        path: root.cfgRoot + "/current_theme"
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: {
            const name = (text() || "aurora").trim();
            if (name.length > 0)
                root.themeName = name;
        }
    }

    FileView {
        id: palette
        path: root.cfgRoot + "/hypr/themes/" + root.themeName + ".lua"
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.parsePalette(text())
    }

    FileView {
        id: shapeState
        path: root.cfgRoot + "/island_shape"
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: {
            const v = (text() || "merged").trim();
            root.islandShape = v.length > 0 ? v : "merged";
        }
    }

    FileView {
        id: dockState
        path: root.cfgRoot + "/dock_enabled"
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.dockEnabled = (text() || "1").trim() !== "0"
    }

    FileView {
        id: positionState
        path: root.cfgRoot + "/island_position"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.islandPosition = (text() || "top").trim() === "bottom" ? "bottom" : "top"
    }

    FileView {
        id: animationStyleState
        path: root.cfgRoot + "/animation_style"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.animationStyle = (text() || "slide").trim() === "popin" ? "popin" : "slide"
    }

    FileView {
        id: uiModeState
        path: root.cfgRoot + "/ui_mode"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.uiMode = (text() || "cleamshin").trim() === "windows" ? "windows" : "cleamshin"
    }

    FileView {
        id: pinsState
        path: root.cfgRoot + "/dock_pins"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: {
            const list = (text() || "").split("\n").map(l => l.trim()).filter(l => l.length > 0);
            if (list.length > 0)
                root.pinnedApps = list;
        }
    }

    FileView {
        id: dockAutohideState
        path: root.cfgRoot + "/dock_autohide"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.dockAutohide = (text() || "1").trim() !== "0"
    }

    FileView {
        id: dockSizeState
        path: root.cfgRoot + "/dock_size"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.dockSize = (text() || "normal").trim() === "large" ? "large" : "normal"
    }

    FileView {
        id: osdState
        path: root.cfgRoot + "/osd_enabled"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.osdEnabled = (text() || "1").trim() !== "0"
    }

    FileView {
        id: clockState
        path: root.cfgRoot + "/clock_seconds"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.clockSeconds = (text() || "0").trim() === "1"
    }

    function setDockAutohide(v) {
        root.dockAutohide = v;
        dockAutohideState.setText(v ? "1\n" : "0\n");
    }

    function setDockSize(v) {
        root.dockSize = v;
        dockSizeState.setText(v + "\n");
    }

    function setOsdEnabled(v) {
        root.osdEnabled = v;
        osdState.setText(v ? "1\n" : "0\n");
    }

    FileView {
        id: acrylicState
        path: root.cfgRoot + "/island_acrylic"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.islandAcrylic = (text() || "1").trim() !== "0"
    }

    FileView {
        id: workspacesState
        path: root.cfgRoot + "/island_workspaces"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.workspaceCount = (text() || "10").trim() === "5" ? 5 : 10
    }

    FileView {
        id: statsState
        path: root.cfgRoot + "/bar_stats"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.showStats = (text() || "1").trim() !== "0"
    }

    function setIslandAcrylic(v) {
        root.islandAcrylic = v;
        acrylicState.setText(v ? "1\n" : "0\n");
    }

    function setWorkspaceCount(n) {
        root.workspaceCount = n;
        workspacesState.setText(n + "\n");
    }

    FileView {
        id: backendState
        path: root.cfgRoot + "/bar_backend"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.barBackend = (text() || "island").trim() === "waybar" ? "waybar" : "island"
    }

    FileView {
        id: wbSeparatedState
        path: root.cfgRoot + "/waybar_separated"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.waybarSeparated = (text() || "1").trim() !== "0"
    }

    FileView {
        id: wbFontState
        path: root.cfgRoot + "/waybar_fontsize"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: {
            const v = (text() || "normal").trim();
            root.waybarFontSize = ["small", "normal", "large"].includes(v) ? v : "normal";
        }
    }

    FileView {
        id: gameModeState
        path: root.cfgRoot + "/game_mode"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.gameMode = (text() || "0").trim() === "1"
    }

    FileView {
        id: wpEngineState
        path: root.cfgRoot + "/wallpaper_engine"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.wallpaperEngine = (text() || "awww").trim() === "quickshell" ? "quickshell" : "awww"
    }

    function setWallpaperEngine(v) {
        root.wallpaperEngine = v;
        wpEngineState.setText(v + "\n");
    }

    FileView {
        id: wbPositionState
        path: root.cfgRoot + "/waybar_position"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: {
            const v = (text() || "top").trim();
            root.waybarPosition = ["top", "bottom", "left", "right"].includes(v) ? v : "top";
        }
    }

    function setWaybarPosition(v) {
        root.waybarPosition = v;
        wbPositionState.setText(v + "\n");
    }

    function setWaybarSeparated(v) {
        root.waybarSeparated = v;
        wbSeparatedState.setText(v ? "1\n" : "0\n");
    }

    function setWaybarFontSize(v) {
        root.waybarFontSize = v;
        wbFontState.setText(v + "\n");
    }

    function setBarBackend(v) {
        root.barBackend = v;
        backendState.setText(v + "\n");
    }

    function setShowStats(v) {
        root.showStats = v;
        statsState.setText(v ? "1\n" : "0\n");
    }

    function setClockSeconds(v) {
        root.clockSeconds = v;
        clockState.setText(v ? "1\n" : "0\n");
    }

    function setPinned(id, pinned) {
        let list = root.pinnedApps.slice();
        if (pinned) {
            if (!list.includes(id))
                list.push(id);
        } else {
            list = list.filter(x => x !== id);
        }
        root.pinnedApps = list;
        pinsState.setText(list.join("\n") + "\n");
    }

    FileView {
        id: sizeState
        path: root.cfgRoot + "/island_size"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.islandSize = (text() || "normal").trim() === "compact" ? "compact" : "normal"
    }

    function setIslandSize(size) {
        root.islandSize = size;
        sizeState.setText(size + "\n");
    }

    function setIslandPosition(pos) {
        root.islandPosition = pos;
        positionState.setText(pos + "\n");
    }

    function setAnimationStyle(style) {
        root.animationStyle = style;
        animationStyleState.setText(style + "\n");
    }

    function setUiMode(mode) {
        root.uiMode = mode;
        uiModeState.setText(mode + "\n");
    }

    function setDockEnabled(enabled) {
        root.dockEnabled = enabled;
        dockState.setText(enabled ? "1\n" : "0\n");
    }

    function setIslandShape(shape) {
        root.islandShape = shape;
        shapeState.setText(shape + "\n");
    }

    FileView {
        id: wallpaperState
        path: root.cfgRoot + "/current_wallpaper"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onTextChanged: root.wallpaperOverride = (text() || "").trim()
    }

    function parsePalette(src) {
        function get(key) {
            const m = src.match(new RegExp("^\\s*" + key + "\\s*=\\s*\"([^\"]*)\"", "m"));
            return m ? m[1] : "";
        }
        themeLabel = get("name") || themeName;
        wallpaper = get("wallpaper") || (themeName + ".jpg");
        if (get("bg")) bg = get("bg");
        if (get("bgAlt")) bgAlt = get("bgAlt");
        if (get("fg")) fg = get("fg");
        if (get("muted")) muted = get("muted");
        if (get("accent")) accent = get("accent");
        if (get("accent2")) accent2 = get("accent2");
        if (get("accentText")) accentText = get("accentText");
        if (get("danger")) danger = get("danger");
    }
}
