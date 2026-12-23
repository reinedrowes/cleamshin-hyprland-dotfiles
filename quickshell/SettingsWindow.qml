import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.UPower
import Quickshell.Hyprland
import Qt.labs.folderlistmodel

// Cleamshin settings - Android Settings style with category pages.
FloatingWindow {
    id: win

    property bool settingsOpen: false
    readonly property string uiFont: "Noto Sans"
    property string search: ""
    property string page: "main"
    property bool dndOn: false
    readonly property string userName: Quickshell.env("USER") || Quickshell.env("LOGNAME") || "user"
    // Toggled on every open so the page reveal replays even when the
    // window reopens on the same page.
    property bool reveal: false

    // One-by-one reveal of the About wordmark. Driven by a timer so it
    // restarts reliably every time the page is shown.
    readonly property string wordmark: "cleamshin"
    property int wordReveal: 0

    function replayWordmark() {
        wordReveal = 1;
        wordTimer.restart();
    }

    Timer {
        id: wordTimer
        interval: 45
        repeat: true
        onTriggered: {
            win.wordReveal += 1;
            if (win.wordReveal >= win.wordmark.length)
                stop();
        }
    }

    visible: settingsOpen
    color: Theme.bg
    implicitWidth: 560
    implicitHeight: 580

    // Start every open on the main page so the page reveal animations
    // (including the About wordmark and the Island page) replay each time.
    onSettingsOpenChanged: {
        if (!settingsOpen) {
            closeResetTimer.restart();
        } else {
            reveal = true;
            if (page === "about") {
                aboutLogo.spinAngle += 360;
                replayWordmark();
            }
        }
    }

    onPageChanged: {
        if (page === "about") {
            aboutLogo.spinAngle += 360;
            replayWordmark();
        } else {
            wordTimer.stop();
            wordReveal = 0;
        }
    }

    Component.onCompleted: {
        if (page === "about")
            replayWordmark();
        avatarProc.running = true;
    }

    Timer {
        id: closeResetTimer
        interval: 400
        onTriggered: {
            if (!win.settingsOpen) {
                win.go("main");
                win.reveal = false;
            }
        }
    }

    function go(page) {
        win.page = page;
        win.search = "";
    }

    readonly property var pageOrder: ["main", "appearance", "island", "waybar", "dock", "notifications", "system", "keys", "about", "wallpaper"]
    readonly property int currentIndex: pageOrder.indexOf(page)

    function pageOffset(target) {
        const i = pageOrder.indexOf(target);
        if (i < 0 || i === currentIndex)
            return 0;
        return i < currentIndex ? -48 : 48;
    }

    readonly property string pageTitle: {
        switch (page) {
            case "appearance": return "Appearance";
            case "island": return "Island";
            case "waybar": return "Waybar";
            case "dock": return "Dock";
            case "notifications": return "Notifications";
            case "system": return "System";
            case "keys": return "Keybinds";
            case "about": return "About";
            case "wallpaper": return "Wallpaper";
            default: return "Settings";
        }
    }

    function entryFor(id) {
        const apps = DesktopEntries.applications.values;
        const wanted = (id || "").toLowerCase();
        return apps.find(e => e.id.toLowerCase() === wanted + ".desktop")
            || apps.find(e => e.id.toLowerCase().startsWith(wanted + "."))
            || apps.find(e => (e.startupClass || "").toLowerCase() === wanted)
            || null;
    }

    function matches(title) {
        return win.search.length === 0
            || title.toLowerCase().includes(win.search.toLowerCase());
    }

    function run(script, args) {
        Quickshell.execDetached([Theme.cfgRoot + "/hypr/scripts/" + script].concat(args || []));
    }

    Process {
        id: dndProc
        command: ["bash", Theme.cfgRoot + "/hypr/scripts/dnd.sh", "status"]
        stdout: StdioCollector {
            id: dndOut
            onStreamFinished: win.dndOn = dndOut.text.trim() === "1"
        }
    }

    // Resolve the profile picture once: ~/.face, ~/.face.icon, a custom
    // avatar in the repo, or the Cleamshin logo as the last resort.
    Process {
        id: avatarProc
        command: ["sh", "-c", "for f in \"$HOME/.face\" \"$HOME/.face.icon\" \"$HOME/.config/cleamshin/assets/avatar.png\" \"$HOME/.config/cleamshin/assets/logo.png\"; do if [ -f \"$f\" ]; then printf %s \"$f\"; exit 0; fi; done"]
        stdout: StdioCollector {
            id: avatarOut
            onStreamFinished: {
                if (avatarOut.text.length > 0)
                    avatarImage.source = "file://" + avatarOut.text;
            }
        }
    }

    Timer {
        interval: 3000
        running: win.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: dndProc.running = true
    }

    Timer {
        id: dndRefresh
        interval: 300
        onTriggered: dndProc.running = true
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 10

        // Slide + fade in when the window opens.
        opacity: win.settingsOpen ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        transform: Translate {
            y: win.settingsOpen ? 0 : -14
            Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.OutQuint } }
        }

        // ---------------- app bar ----------------
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                width: 34
                height: 34
                radius: 17
                visible: win.page !== "main"
                color: backHover.hovered ? Theme.pressed : Theme.hover

                Text {
                    anchors.centerIn: parent
                    text: "←"
                    font.pixelSize: 15
                    color: Theme.fg
                }

                HoverHandler { id: backHover }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: win.go("main")
                }
            }

            Text {
                text: win.pageTitle
                visible: win.page !== "main"
                font.family: win.uiFont
                font.pixelSize: 22
                font.weight: Font.Bold
                color: Theme.fg
            }

            // Search pill (main page, like Android Settings)
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 46
                radius: 23
                opacity: win.reveal && win.page === "main" ? 1 : 0
                visible: opacity > 0
                scale: win.reveal && win.page === "main" ? 1 : 0.92
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.05 } }
                transform: Translate {
                    x: win.pageOffset("main")
                    y: win.reveal && win.page === "main" ? 0 : 10
                    Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                }
                color: Theme.bgAlt
                border.width: 1
                border.color: searchInput.activeFocus ? Theme.accent : Theme.border

                Item {
                    width: 14
                    height: 14
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 18

                    Rectangle {
                        width: 10
                        height: 10
                        radius: 5
                        color: "transparent"
                        border.width: 1.5
                        border.color: Theme.muted
                    }

                    Rectangle {
                        x: 8
                        y: 8
                        width: 6
                        height: 1.5
                        radius: 1
                        color: Theme.muted
                        rotation: 45
                        transformOrigin: Item.Left
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 40
                    text: "Search Settings"
                    visible: searchInput.text.length === 0
                    font.family: win.uiFont
                    font.pixelSize: 12
                    color: Theme.muted
                }

                TextInput {
                    id: searchInput
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 40
                    anchors.rightMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    text: win.search
                    onTextChanged: win.search = text
                    color: Theme.fg
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.accentText
                    font.family: win.uiFont
                    font.pixelSize: 12
                    clip: true
                }
            }

            Item { Layout.fillWidth: win.page !== "main" }

            Rectangle {
                width: 34
                height: 34
                radius: 17
                color: closeHover.hovered ? Theme.pressed : Theme.hover

                Text {
                    anchors.centerIn: parent
                    text: "×"
                    font.pixelSize: 17
                    color: Theme.fg
                }

                HoverHandler { id: closeHover }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: win.settingsOpen = false
                }
            }
        }

        // ---------------- pages ----------------
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            // ============ MAIN ============
            Flickable {
                anchors.fill: parent
                opacity: win.reveal && win.page === "main" ? 1 : 0
                visible: opacity > 0
                scale: win.reveal && win.page === "main" ? 1 : 0.92
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.05 } }
                contentWidth: width
                contentHeight: mainCol.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: mainCol
                    width: parent.width
                    spacing: 8

                    // Profile header
                    Row {
                        width: parent.width
                        spacing: 14
                        topPadding: 4
                        bottomPadding: 10

                        ClippingRectangle {
                            width: 64
                            height: 64
                            radius: 32
                            color: Theme.accentSoft

                            Image {
                                id: avatarImage
                                anchors.fill: parent
                                source: ""
                                sourceSize.width: 128
                                sourceSize.height: 128
                                fillMode: Image.PreserveAspectCrop
                                smooth: true
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Text {
                                text: "Hello, " + win.userName
                                font.family: win.uiFont
                                font.pixelSize: 22
                                font.weight: Font.Bold
                                color: Theme.fg
                            }

                            Text {
                                text: (DeviceInfo.distro.length > 0 ? DeviceInfo.distro : "Cleamshin")
                                      + (DeviceInfo.host.length > 0 ? "  ·  " + DeviceInfo.host : "")
                                font.family: win.uiFont
                                font.pixelSize: 10
                                color: Theme.muted
                            }
                        }
                    }

                    CategoryRow {
                        revealIndex: 0
                        title: "Appearance"
                        sub: Theme.themeLabel + " theme"
                        glyph: "\uf1fc"
                        bubbleColor: Theme.accent
                        visible: win.matches(title)
                        onClicked: win.go("appearance")
                    }

                    CategoryRow {
                        revealIndex: 1
                        title: "Island"
                        sub: Theme.islandShape + " · " + Theme.islandPosition + " · " + Theme.islandSize
                        glyph: "\uf108"
                        bubbleColor: Theme.accent2
                        visible: win.matches(title)
                        onClicked: win.go("island")
                    }

                    CategoryRow {
                        revealIndex: 2
                        title: "Waybar"
                        sub: Theme.barBackend === "waybar" ? "Active backend" : "Alternative bar"
                        glyph: "\uf0c9"
                        bubbleColor: Theme.accent
                        visible: win.matches(title)
                        onClicked: win.go("waybar")
                    }

                    CategoryRow {
                        revealIndex: 3
                        title: "Dock"
                        sub: Theme.dockEnabled ? "Enabled" : "Disabled"
                        glyph: "\uf009"
                        bubbleColor: Theme.accent
                        visible: win.matches(title)
                        onClicked: win.go("dock")
                    }

                    CategoryRow {
                        revealIndex: 4
                        title: "Notifications"
                        sub: win.dndOn ? "Do not disturb" : "Normal"
                        glyph: "\uf0f3"
                        bubbleColor: Theme.danger
                        visible: win.matches(title)
                        onClicked: win.go("notifications")
                    }

                    CategoryRow {
                        revealIndex: 5
                        title: "System"
                        sub: DeviceInfo.product
                        glyph: "\uf109"
                        bubbleColor: Theme.accent2
                        visible: win.matches(title)
                        onClicked: win.go("system")
                    }

                    CategoryRow {
                        revealIndex: 6
                        title: "Keybinds"
                        sub: "Cheat sheet"
                        glyph: "\uf11c"
                        bubbleColor: Theme.accent
                        visible: win.matches(title)
                        onClicked: win.go("keys")
                    }

                    CategoryRow {
                        revealIndex: 7
                        title: "About"
                        sub: "Cleamshin dotfiles"
                        glyph: "\uf05a"
                        bubbleColor: Theme.accent
                        visible: win.matches(title)
                        onClicked: win.go("about")
                    }
                }
            }

            // ============ APPEARANCE ============
            Flickable {
                anchors.fill: parent
                opacity: win.reveal && win.page === "appearance" ? 1 : 0
                visible: opacity > 0
                scale: win.reveal && win.page === "appearance" ? 1 : 0.92
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.05 } }
                transform: Translate {
                    x: win.pageOffset("appearance")
                    y: win.reveal && win.page === "appearance" ? 0 : 10
                    Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                }
                contentWidth: width
                contentHeight: appearanceCol.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: appearanceCol
                    width: parent.width
                    spacing: 4

                    SectionLabel { text: "THEME" }

                    Item {
                        width: parent.width
                        height: 128

                        ThemeCarousel {
                            id: themeCarousel
                            width: parent.width
                            height: 110
                            active: win.page === "appearance"
                        }

                        // Tizen-style page dots
                        Row {
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 5

                            Repeater {
                                model: Theme.themeNames

                                delegate: Rectangle {
                                    required property string modelData
                                    width: Theme.themeName === modelData ? 14 : 5
                                    height: 5
                                    radius: 2.5
                                    color: Theme.themeName === modelData
                                           ? (Theme.accents[modelData] !== undefined ? Theme.accents[modelData] : Theme.accent)
                                           : Theme.track
                                    anchors.verticalCenter: parent.verticalCenter
                                    Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                                    Behavior on color { ColorAnimation { duration: 240 } }
                                }
                            }
                        }
                    }

                    SettingRow {
                        title: "Window animations"
                        sub: Theme.animationStyle === "popin" ? "Pop-in" : "Slide"
                        glyph: "\uf0d0"
                        bubbleColor: Theme.accent

                        SettingChip {
                            text: "Slide"
                            selected: Theme.animationStyle !== "popin"
                            onClicked: win.run("animation-style.sh", ["slide"])
                        }
                        SettingChip {
                            text: "Pop-in"
                            selected: Theme.animationStyle === "popin"
                            onClicked: win.run("animation-style.sh", ["popin"])
                        }
                    }

                    SectionLabel { text: "WALLPAPER" }

                    SettingRow {
                        title: "Wallpaper engine"
                        sub: Theme.wallpaperEngine === "awww" ? "awww (circle transition)" : "Quickshell layer"
                        glyph: "\uf013"
                        bubbleColor: Theme.accent

                        SettingChip {
                            text: "awww"
                            selected: Theme.wallpaperEngine === "awww"
                            onClicked: {
                                Theme.setWallpaperEngine("awww");
                                win.run("wallpaper.sh");
                            }
                        }
                        SettingChip {
                            text: "Quickshell"
                            selected: Theme.wallpaperEngine === "quickshell"
                            onClicked: Theme.setWallpaperEngine("quickshell")
                        }
                    }

                    SettingRow {
                        title: "Wallpaper"
                        sub: "Pick from your collection"
                        glyph: "\uf03e"
                        bubbleColor: Theme.accent2

                        SettingChip {
                            text: "Browse"
                            onClicked: win.go("wallpaper")
                        }
                    }

                    SettingRow {
                        title: "Wallpaper theme"
                        sub: "Generate colors from the current wallpaper"
                        glyph: "\uf1fc"
                        bubbleColor: Theme.accent

                        SettingChip {
                            text: "Generate"
                            onClicked: win.run("wallpaper-theme.sh")
                        }
                    }

                    SettingRow {
                        title: "Theme picker"
                        sub: "Rofi theme menu"
                        glyph: "\uf0d0"
                        bubbleColor: Theme.accent

                        SettingChip {
                            text: "Open"
                            onClicked: win.run("theme-menu.sh")
                        }
                    }
                }
            }

            // ============ ISLAND ============
            Flickable {
                anchors.fill: parent
                opacity: win.reveal && win.page === "island" ? 1 : 0
                visible: opacity > 0
                scale: win.reveal && win.page === "island" ? 1 : 0.92
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.05 } }
                transform: Translate {
                    x: win.pageOffset("island")
                    y: win.reveal && win.page === "island" ? 0 : 10
                    Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                }
                contentWidth: width
                contentHeight: islandCol.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: islandCol
                    width: parent.width
                    spacing: 4

                    SectionLabel { text: "LAYOUT" }

                    SettingRow {
                        title: "Island shape"
                        sub: Theme.islandShape === "merged" ? "Merged pill" : "Separated pills"
                        glyph: "\uf009"
                        bubbleColor: Theme.accent

                        SettingChip {
                            text: "Merged"
                            selected: Theme.islandShape === "merged"
                            onClicked: Theme.setIslandShape("merged")
                        }
                        SettingChip {
                            text: "Separated"
                            selected: Theme.islandShape === "separated"
                            onClicked: Theme.setIslandShape("separated")
                        }
                    }

                    SettingRow {
                        title: "Island position"
                        sub: {
                            switch (Theme.islandPosition) {
                                case "bottom": return "Bottom of screen";
                                case "left": return "Left edge";
                                case "right": return "Right edge";
                                default: return "Top of screen";
                            }
                        }
                        glyph: "\uf0b2"
                        bubbleColor: Theme.accent2

                        SettingChip {
                            text: "Top"
                            selected: Theme.islandPosition === "top"
                            onClicked: Theme.setIslandPosition("top")
                        }
                        SettingChip {
                            text: "Bottom"
                            selected: Theme.islandPosition === "bottom"
                            onClicked: Theme.setIslandPosition("bottom")
                        }
                        SettingChip {
                            text: "Left"
                            selected: Theme.islandPosition === "left"
                            onClicked: Theme.setIslandPosition("left")
                        }
                        SettingChip {
                            text: "Right"
                            selected: Theme.islandPosition === "right"
                            onClicked: Theme.setIslandPosition("right")
                        }
                    }

                    SettingRow {
                        title: "Island size"
                        sub: Theme.islandSize === "compact" ? "Compact" : "Normal"
                        glyph: "\uf065"
                        bubbleColor: Theme.accent

                        SettingChip {
                            text: "Normal"
                            selected: Theme.islandSize === "normal"
                            onClicked: Theme.setIslandSize("normal")
                        }
                        SettingChip {
                            text: "Compact"
                            selected: Theme.islandSize === "compact"
                            onClicked: Theme.setIslandSize("compact")
                        }
                    }

                    SectionLabel { text: "DISPLAY" }

                    SettingRow {
                        title: "On-screen display"
                        sub: Theme.osdEnabled ? "Volume / brightness popup" : "Disabled"
                        glyph: "\uf06e"
                        bubbleColor: Theme.accent2

                        SettingChip {
                            text: "On"
                            selected: Theme.osdEnabled
                            onClicked: Theme.setOsdEnabled(true)
                        }
                        SettingChip {
                            text: "Off"
                            selected: !Theme.osdEnabled
                            onClicked: Theme.setOsdEnabled(false)
                        }
                    }

                    SettingRow {
                        title: "Acrylic island"
                        sub: Theme.islandAcrylic ? "Translucent glass" : "Solid"
                        glyph: "\uf0eb"
                        bubbleColor: Theme.accent2

                        SettingChip {
                            text: "On"
                            selected: Theme.islandAcrylic
                            onClicked: Theme.setIslandAcrylic(true)
                        }
                        SettingChip {
                            text: "Off"
                            selected: !Theme.islandAcrylic
                            onClicked: Theme.setIslandAcrylic(false)
                        }
                    }

                    SettingRow {
                        title: "Workspaces shown"
                        sub: Theme.workspaceCount + " dots"
                        glyph: "\uf00a"
                        bubbleColor: Theme.accent

                        SettingChip {
                            text: "5"
                            selected: Theme.workspaceCount === 5
                            onClicked: Theme.setWorkspaceCount(5)
                        }
                        SettingChip {
                            text: "10"
                            selected: Theme.workspaceCount === 10
                            onClicked: Theme.setWorkspaceCount(10)
                        }
                    }

                    SettingRow {
                        title: "Header stats"
                        sub: Theme.showStats ? "CPU and RAM chips" : "Hidden"
                        glyph: "\uf201"
                        bubbleColor: Theme.accent2

                        SettingChip {
                            text: "On"
                            selected: Theme.showStats
                            onClicked: Theme.setShowStats(true)
                        }
                        SettingChip {
                            text: "Off"
                            selected: !Theme.showStats
                            onClicked: Theme.setShowStats(false)
                        }
                    }

                    SettingRow {
                        title: "Clock seconds"
                        sub: Theme.clockSeconds ? "HH:mm:ss" : "HH:mm"
                        glyph: "\uf017"
                        bubbleColor: Theme.accent

                        SettingChip {
                            text: "On"
                            selected: Theme.clockSeconds
                            onClicked: Theme.setClockSeconds(true)
                        }
                        SettingChip {
                            text: "Off"
                            selected: !Theme.clockSeconds
                            onClicked: Theme.setClockSeconds(false)
                        }
                    }
                }
            }

            // ============ WAYBAR ============
            Flickable {
                opacity: win.reveal && win.page === "waybar" ? 1 : 0
                visible: opacity > 0
                scale: win.reveal && win.page === "waybar" ? 1 : 0.92
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.05 } }
                transform: Translate {
                    x: win.pageOffset("waybar")
                    y: win.reveal && win.page === "waybar" ? 0 : 10
                    Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                }

                anchors.fill: parent
                contentWidth: width
                contentHeight: waybarCol.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: waybarCol
                    width: parent.width
                    spacing: 4

                    SectionLabel { text: "BACKEND" }

                    SettingRow {
                        title: "Bar"
                        sub: Theme.barBackend === "waybar" ? "Waybar" : "Island (Quickshell)"
                        glyph: "\uf108"
                        bubbleColor: Theme.accent2

                        SettingChip {
                            text: "Island"
                            selected: Theme.barBackend === "island"
                            onClicked: win.run("bar-switch.sh", ["island"])
                        }
                        SettingChip {
                            text: "Waybar"
                            selected: Theme.barBackend === "waybar"
                            onClicked: win.run("bar-switch.sh", ["waybar"])
                        }
                    }

                    SectionLabel { text: "WAYBAR LOOK" }

                    SettingRow {
                        title: "Separated pills"
                        sub: Theme.waybarSeparated ? "One pill per section" : "Single bar"
                        glyph: "\uf0c9"
                        bubbleColor: Theme.accent

                        SettingChip {
                            text: "On"
                            selected: Theme.waybarSeparated
                            onClicked: {
                                Theme.setWaybarSeparated(true);
                                win.run("waybar-set.sh");
                            }
                        }
                        SettingChip {
                            text: "Off"
                            selected: !Theme.waybarSeparated
                            onClicked: {
                                Theme.setWaybarSeparated(false);
                                win.run("waybar-set.sh");
                            }
                        }
                    }

                    SettingRow {
                        title: "Waybar position"
                        sub: Theme.waybarPosition.charAt(0).toUpperCase() + Theme.waybarPosition.slice(1)
                        glyph: "\uf0b2"
                        bubbleColor: Theme.accent

                        SettingChip {
                            text: "Top"
                            selected: Theme.waybarPosition === "top"
                            onClicked: {
                                Theme.setWaybarPosition("top");
                                win.run("waybar-set.sh");
                            }
                        }
                        SettingChip {
                            text: "Bottom"
                            selected: Theme.waybarPosition === "bottom"
                            onClicked: {
                                Theme.setWaybarPosition("bottom");
                                win.run("waybar-set.sh");
                            }
                        }
                        SettingChip {
                            text: "Left"
                            selected: Theme.waybarPosition === "left"
                            onClicked: {
                                Theme.setWaybarPosition("left");
                                win.run("waybar-set.sh");
                            }
                        }
                        SettingChip {
                            text: "Right"
                            selected: Theme.waybarPosition === "right"
                            onClicked: {
                                Theme.setWaybarPosition("right");
                                win.run("waybar-set.sh");
                            }
                        }
                    }

                    SettingRow {
                        title: "Font size"
                        sub: Theme.waybarFontSize
                        glyph: "\uf031"
                        bubbleColor: Theme.accent2

                        SettingChip {
                            text: "Small"
                            selected: Theme.waybarFontSize === "small"
                            onClicked: {
                                Theme.setWaybarFontSize("small");
                                win.run("waybar-set.sh");
                            }
                        }
                        SettingChip {
                            text: "Normal"
                            selected: Theme.waybarFontSize === "normal"
                            onClicked: {
                                Theme.setWaybarFontSize("normal");
                                win.run("waybar-set.sh");
                            }
                        }
                        SettingChip {
                            text: "Large"
                            selected: Theme.waybarFontSize === "large"
                            onClicked: {
                                Theme.setWaybarFontSize("large");
                                win.run("waybar-set.sh");
                            }
                        }
                    }

                    SectionLabel { text: "MAINTENANCE" }

                    Flow {
                        width: parent.width
                        spacing: 6

                        SettingChip {
                            text: "Restart Waybar"
                            onClicked: win.run("waybar-set.sh")
                        }
                        SettingChip {
                            text: "Open config"
                            onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/cleamshin-files-gui", Theme.cfgRoot + "/waybar"])
                        }
                        SettingChip {
                            text: "Theme colors"
                            onClicked: win.page = "appearance"
                        }
                    }

                    Text {
                        topPadding: 8
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: "Waybar colors follow the active theme (colors.css is regenerated on theme change)."
                        font.family: win.uiFont
                        font.pixelSize: 8
                        color: Theme.muted
                    }
                }
            }

            // ============ DOCK ============
            Flickable {
                anchors.fill: parent
                opacity: win.reveal && win.page === "dock" ? 1 : 0
                visible: opacity > 0
                scale: win.reveal && win.page === "dock" ? 1 : 0.92
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.05 } }
                transform: Translate {
                    x: win.pageOffset("dock")
                    y: win.reveal && win.page === "dock" ? 0 : 10
                    Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                }
                contentWidth: width
                contentHeight: dockCol.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: dockCol
                    width: parent.width
                    spacing: 4

                    SectionLabel { text: "BEHAVIOR" }

                    SettingRow {
                        title: "Dock"
                        sub: Theme.dockEnabled ? "Enabled" : "Disabled"
                        glyph: "\uf009"
                        bubbleColor: Theme.accent

                        SettingChip {
                            text: "On"
                            selected: Theme.dockEnabled
                            onClicked: Theme.setDockEnabled(true)
                        }
                        SettingChip {
                            text: "Off"
                            selected: !Theme.dockEnabled
                            onClicked: Theme.setDockEnabled(false)
                        }
                    }

                    SettingRow {
                        title: "Autohide"
                        sub: Theme.dockAutohide ? "Hides when apps are open" : "Always visible"
                        glyph: "\uf070"
                        bubbleColor: Theme.accent2

                        SettingChip {
                            text: "On"
                            selected: Theme.dockAutohide
                            onClicked: Theme.setDockAutohide(true)
                        }
                        SettingChip {
                            text: "Off"
                            selected: !Theme.dockAutohide
                            onClicked: Theme.setDockAutohide(false)
                        }
                    }

                    SettingRow {
                        title: "Dock size"
                        sub: Theme.dockSize === "large" ? "Large" : "Normal"
                        glyph: "\uf065"
                        bubbleColor: Theme.accent

                        SettingChip {
                            text: "Normal"
                            selected: Theme.dockSize === "normal"
                            onClicked: Theme.setDockSize("normal")
                        }
                        SettingChip {
                            text: "Large"
                            selected: Theme.dockSize === "large"
                            onClicked: Theme.setDockSize("large")
                        }
                    }

                    SectionLabel { text: "RUNNING APPS" }

                    Repeater {
                        model: win.runningApps

                        delegate: Rectangle {
                            required property string modelData
                            width: parent.width
                            height: 34
                            radius: 12
                            color: Theme.bgAlt

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    const entry = win.entryFor(modelData);
                                    if (entry)
                                        entry.execute();
                                }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 8
                                spacing: 6

                                Text {
                                    text: modelData
                                    font.family: win.uiFont
                                    font.pixelSize: 10
                                    color: Theme.fg
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                                SettingChip {
                                    width: 52
                                    height: 20
                                    text: Theme.pinnedApps.includes(modelData) ? "Unpin" : "Pin"
                                    onClicked: Theme.setPinned(modelData, !Theme.pinnedApps.includes(modelData))
                                }
                            }
                        }
                    }

                    SectionLabel { text: "PINNED APPS" }

                    Repeater {
                        model: Theme.pinnedApps

                        delegate: Rectangle {
                            required property string modelData
                            width: parent.width
                            height: 34
                            radius: 12
                            color: Theme.bgAlt

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 8
                                spacing: 6

                                Text {
                                    text: modelData
                                    font.family: win.uiFont
                                    font.pixelSize: 10
                                    color: Theme.fg
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                                SettingChip {
                                    width: 52
                                    height: 20
                                    text: "Unpin"
                                    onClicked: Theme.setPinned(modelData, false)
                                }
                            }
                        }
                    }
                }

                SectionLabel { text: "PIN APPS" }

                SettingRow {
                    title: "Pin an app"
                    sub: "Choose from the app menu"
                    glyph: "\uf067"
                    bubbleColor: Theme.accent

                    SettingChip {
                        text: "Choose…"
                        onClicked: Quickshell.execDetached([Theme.cfgRoot + "/rofi/pin-picker.sh"])
                    }
                }
            }

            // ============ NOTIFICATIONS ============
            Flickable {
                anchors.fill: parent
                opacity: win.reveal && win.page === "notifications" ? 1 : 0
                visible: opacity > 0
                scale: win.reveal && win.page === "notifications" ? 1 : 0.92
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.05 } }
                transform: Translate {
                    x: win.pageOffset("notifications")
                    y: win.reveal && win.page === "notifications" ? 0 : 10
                    Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                }
                contentWidth: width
                contentHeight: notifCol.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: notifCol
                    width: parent.width
                    spacing: 4

                    SectionLabel { text: "NOTIFICATIONS" }

                    SettingRow {
                        title: "Do not disturb"
                        sub: win.dndOn ? "Notifications hidden" : "Notifications on"
                        glyph: "\uf0f3"
                        bubbleColor: Theme.danger

                        SettingChip {
                            text: win.dndOn ? "On" : "Off"
                            selected: win.dndOn
                            onClicked: {
                                win.run("dnd.sh", ["toggle"]);
                                dndRefresh.restart();
                            }
                        }
                    }
                }
            }

            // ============ SYSTEM ============
            Flickable {
                anchors.fill: parent
                opacity: win.reveal && win.page === "system" ? 1 : 0
                visible: opacity > 0
                scale: win.reveal && win.page === "system" ? 1 : 0.92
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.05 } }
                transform: Translate {
                    x: win.pageOffset("system")
                    y: win.reveal && win.page === "system" ? 0 : 10
                    Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                }
                contentWidth: width
                contentHeight: systemCol.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: systemCol
                    width: parent.width
                    spacing: 10

                    // One UI style device hero card
                    Rectangle {
                        width: parent.width
                        radius: 28
                        color: Theme.bgAlt
                        implicitHeight: deviceColumn.height + 40
                        transform: Translate {
                            x: win.reveal && win.page === "system" ? 0 : 26
                            Behavior on x {
                                NumberAnimation { duration: 460; easing.type: Easing.OutQuint }
                            }
                        }

                        Column {
                            id: deviceColumn
                            width: parent.width - 40
                            anchors.centerIn: parent
                            spacing: 16

                            Row {
                                width: parent.width
                                spacing: 16

                                Rectangle {
                                    width: 116
                                    height: 100
                                    radius: 24
                                    color: Theme.hover

                                    Image {
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        source: DeviceInfo.deviceImage.length > 0 ? "file://" + DeviceInfo.deviceImage : ""
                                        sourceSize.width: 220
                                        sourceSize.height: 180
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        smooth: true
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        visible: DeviceInfo.deviceImage.length === 0
                                        text: "\uf03e"
                                        font.family: win.uiFont
                                        font.pixelSize: 24
                                        color: Theme.muted
                                    }
                                }

                                Column {
                                    width: parent.width - 132
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 6

                                    Text {
                                        width: parent.width
                                        text: DeviceInfo.product.length > 0 ? DeviceInfo.product : "Unknown machine"
                                        elide: Text.ElideRight
                                        font.family: win.uiFont
                                        font.pixelSize: 18
                                        font.weight: Font.Bold
                                        color: Theme.fg
                                    }

                                    Rectangle {
                                        width: distroRow.width + 16
                                        height: 24
                                        radius: 12
                                        color: Theme.accentSoft
                                        visible: DeviceInfo.distro.length > 0

                                        Row {
                                            id: distroRow
                                            anchors.centerIn: parent
                                            spacing: 5

                                            Image {
                                                width: 12
                                                height: 12
                                                anchors.verticalCenter: parent.verticalCenter
                                                visible: DeviceInfo.distroLogo.length > 0
                                                source: DeviceInfo.distroLogo.length > 0 ? "file://" + DeviceInfo.distroLogo : ""
                                                sourceSize.width: 24
                                                sourceSize.height: 24
                                                fillMode: Image.PreserveAspectFit
                                                smooth: true
                                            }

                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: DeviceInfo.distro
                                                font.family: win.uiFont
                                                font.pixelSize: 9
                                                font.weight: Font.DemiBold
                                                color: Theme.accent
                                            }
                                        }
                                    }

                                    Text {
                                        width: parent.width
                                        text: DeviceInfo.vendor + (DeviceInfo.host.length > 0 ? "  ·  " + DeviceInfo.host : "")
                                        elide: Text.ElideRight
                                        font.family: win.uiFont
                                        font.pixelSize: 9
                                        color: Theme.muted
                                    }
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: Theme.border
                            }

                            Column {
                                width: parent.width
                                spacing: 2

                                InfoLine { label: "Type"; value: DeviceInfo.chassis; labelSize: 10; valueSize: 11; rowHeight: 24 }
                                InfoLine { label: "Model"; value: DeviceInfo.product + (DeviceInfo.version.length > 0 ? "  ·  " + DeviceInfo.version : ""); labelSize: 10; valueSize: 11; rowHeight: 24 }
                                InfoLine { label: "Firmware"; value: (DeviceInfo.biosVendor + " " + DeviceInfo.biosVersion).trim() + (DeviceInfo.biosDate.length > 0 ? "  ·  " + DeviceInfo.biosDate : ""); labelSize: 10; valueSize: 11; rowHeight: 24 }
                                InfoLine { label: "Board"; value: DeviceInfo.board; labelSize: 10; valueSize: 11; rowHeight: 24 }
                                InfoLine { label: "CPU"; value: DeviceInfo.cpu + (DeviceInfo.cores > 0 ? "  ·  " + DeviceInfo.cores + " threads" : ""); labelSize: 10; valueSize: 11; rowHeight: 24 }
                                InfoLine { label: "GPU"; value: DeviceInfo.gpu; labelSize: 10; valueSize: 11; rowHeight: 24 }
                                InfoLine { label: "Memory"; value: DeviceInfo.memory > 0 ? DeviceInfo.memory + " GB" : "-"; labelSize: 10; valueSize: 11; rowHeight: 24 }
                                InfoLine { label: "Kernel"; value: DeviceInfo.kernel; labelSize: 10; valueSize: 11; rowHeight: 24 }
                                InfoLine { label: "Battery"; value: UPower.displayDevice.isLaptopBattery ? Math.round(UPower.displayDevice.percentage) + "%  ·  " + (UPower.onBattery ? "On battery" : "Plugged in") : "-"; labelSize: 10; valueSize: 11; rowHeight: 24 }
                            }
                        }
                    }

                    // Device picture row
                    Rectangle {
                        width: parent.width
                        radius: 24
                        color: Theme.bgAlt
                        implicitHeight: 78
                        transform: Translate {
                            x: win.reveal && win.page === "system" ? 0 : 26
                            Behavior on x {
                                SequentialAnimation {
                                    PauseAnimation { duration: win.reveal && win.page === "system" ? 40 : 0 }
                                    NumberAnimation { duration: 460; easing.type: Easing.OutQuint }
                                }
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 18
                            anchors.rightMargin: 16
                            spacing: 14

                            Rectangle {
                                width: 42
                                height: 42
                                radius: 16
                                color: Theme.accentSoft

                                Text {
                                    anchors.centerIn: parent
                                    text: "\uf03e"
                                    font.family: win.uiFont
                                    font.pixelSize: 16
                                    color: Theme.accent
                                }
                            }

                            ColumnLayout {
                                spacing: 1

                                Text {
                                    text: "Device picture"
                                    font.family: win.uiFont
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    color: Theme.fg
                                }

                                Text {
                                    text: "Shown on the device card"
                                    font.family: win.uiFont
                                    font.pixelSize: 9
                                    color: Theme.muted
                                }
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                width: 86
                                height: 34
                                radius: 17
                                color: chooseHover.hovered ? Theme.accent : Theme.hover
                                Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "Choose"
                                    font.family: win.uiFont
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                    color: chooseHover.hovered ? Theme.accentText : Theme.fg
                                }

                                HoverHandler {
                                    id: chooseHover
                                    cursorShape: Qt.PointingHandCursor
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        win.run("device-picture.sh");
                                        devicePictureRefresh.restart();
                                    }
                                }
                            }
                        }
                    }

                    Timer {
                        id: devicePictureRefresh
                        interval: 1200
                        onTriggered: DeviceInfo.reload()
                    }

                    // Power profile
                    Rectangle {
                        width: parent.width
                        radius: 24
                        color: Theme.bgAlt
                        implicitHeight: powerColumn.height + 34
                        transform: Translate {
                            x: win.reveal && win.page === "system" ? 0 : 26
                            Behavior on x {
                                SequentialAnimation {
                                    PauseAnimation { duration: win.reveal && win.page === "system" ? 80 : 0 }
                                    NumberAnimation { duration: 460; easing.type: Easing.OutQuint }
                                }
                            }
                        }

                        Column {
                            id: powerColumn
                            width: parent.width - 34
                            anchors.centerIn: parent
                            spacing: 12

                            Column {
                                spacing: 1

                                Text {
                                    text: "Power profile"
                                    font.family: win.uiFont
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                    color: Theme.fg
                                }

                                Text {
                                    text: "Battery / performance mode"
                                    font.family: win.uiFont
                                    font.pixelSize: 9
                                    color: Theme.muted
                                }
                            }

                            Row {
                                spacing: 8

                                Repeater {
                                    model: [
                                        { label: "Saver", value: PowerProfile.PowerSaver },
                                        { label: "Balanced", value: PowerProfile.Balanced },
                                        { label: "Performance", value: PowerProfile.Performance },
                                    ]

                                    delegate: Rectangle {
                                        required property var modelData
                                        width: (powerColumn.width - 16) / 3
                                        height: 42
                                        radius: 21
                                        color: PowerProfiles.profile === modelData.value ? Theme.accent : Theme.hover
                                        Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            font.family: win.uiFont
                                            font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                            color: PowerProfiles.profile === modelData.value ? Theme.accentText : Theme.muted
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: PowerProfiles.profile = modelData.value
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ============ KEYBINDS ============
            Flickable {
                anchors.fill: parent
                opacity: win.reveal && win.page === "keys" ? 1 : 0
                visible: opacity > 0
                scale: win.reveal && win.page === "keys" ? 1 : 0.92
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.05 } }
                transform: Translate {
                    x: win.pageOffset("keys")
                    y: win.reveal && win.page === "keys" ? 0 : 10
                    Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                }
                contentWidth: width
                contentHeight: keysCol.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: keysCol
                    width: parent.width
                    spacing: 4

                    SectionLabel { text: "SHORTCUTS" }

                    Item {
                        width: parent.width
                        height: keysList.height + 16

                        Rectangle {
                            anchors.fill: parent
                            radius: 16
                            color: Theme.bgAlt
                            border.width: 1
                            border.color: Theme.border

                            Column {
                                id: keysList
                                width: parent.width - 24
                                anchors.centerIn: parent
                                spacing: 5

                                InfoLine { label: "Terminal"; value: "Super + T" }
                                InfoLine { label: "File manager"; value: "Super + E" }
                                InfoLine { label: "App menu"; value: "Super + A" }
                                InfoLine { label: "Island menu"; value: "Super + Space" }
                                InfoLine { label: "Wallpaper"; value: "Super + W" }
                                InfoLine { label: "Power menu"; value: "Super + P" }
                                InfoLine { label: "Float window"; value: "Super + D" }
                                InfoLine { label: "Lock"; value: "Super + L" }
                                InfoLine { label: "Close window"; value: "Super + Q" }
                                InfoLine { label: "Focus"; value: "Super + arrows / HJL" }
                                InfoLine { label: "Keybinds menu"; value: "Super + K" }
                                InfoLine { label: "Move window"; value: "Super + Shift + arrows" }
                                InfoLine { label: "Resize window"; value: "Super + Ctrl + arrows" }
                                InfoLine { label: "Theme picker"; value: "Super + Shift + T" }
                                InfoLine { label: "Settings"; value: "Super + Shift + comma" }
                            }
                        }
                    }
                }
            }

            // ============ ABOUT ============
            Flickable {
                opacity: win.reveal && win.page === "about" ? 1 : 0
                visible: opacity > 0
                scale: win.reveal && win.page === "about" ? 1 : 0.92
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.05 } }
                transform: Translate {
                    x: win.pageOffset("about")
                    y: win.reveal && win.page === "about" ? 0 : 10
                    Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                }

                anchors.fill: parent
                contentWidth: width
                contentHeight: aboutCol.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: aboutCol
                    width: parent.width
                    spacing: 4

                    SectionLabel { text: "ABOUT" }

                    Rectangle {
                        width: parent.width
                        height: 128
                        radius: 20
                        color: Theme.bgAlt
                        border.width: 1
                        border.color: Theme.border

                        Column {
                            anchors.centerIn: parent
                            spacing: 6

                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 8

                                // Zoom in when the About page opens.
                                scale: win.page === "about" ? 1 : 0.7
                                opacity: win.reveal && win.page === "about" ? 1 : 0
                                Behavior on scale { NumberAnimation { duration: 450; easing.type: Easing.OutBack; easing.overshoot: 1.35 } }
                                Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

                                Image {
                                    id: aboutLogo
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 30
                                    height: 30
                                    // Always spins forward, never rewinds.
                                    property real spinAngle: 0
                                    rotation: spinAngle
                                    Behavior on spinAngle { NumberAnimation { duration: 2200; easing.type: Easing.OutQuint } }
                                    source: "file://" + Theme.cfgRoot + "/assets/logo.png"
                                    sourceSize.width: 60
                                    sourceSize.height: 60
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true
                                }

                                Row {
                                    anchors.verticalCenter: parent.verticalCenter

                                    Repeater {
                                        model: win.wordmark.split("")

                                        delegate: Text {
                                            required property string modelData
                                            required property int index

                                            text: modelData
                                            font.family: win.uiFont
                                            font.pixelSize: 26
                                            font.weight: Font.Bold
                                            color: Theme.fg

                                            opacity: index < win.wordReveal ? 1 : 0
                                            scale: index < win.wordReveal ? 1 : 0.3

                                            Behavior on opacity {
                                                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                                            }
                                            Behavior on scale {
                                                NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.7 }
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "Hyprland dotfiles  ·  v1.1"
                                font.family: win.uiFont
                                font.pixelSize: 10
                                color: Theme.muted
                            }

                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 5

                                Repeater {
                                    model: Theme.themeNames
                                    delegate: Rectangle {
                                        required property string modelData
                                        width: 8
                                        height: 8
                                        radius: 4
                                        color: Theme.accents[modelData] !== undefined ? Theme.accents[modelData] : Theme.muted
                                    }
                                }
                            }
                        }
                    }

                    SectionLabel { text: "DETAILS" }

                    Item {
                        width: parent.width
                        height: aboutDetails.height + 16

                        Rectangle {
                            anchors.fill: parent
                            radius: 16
                            color: Theme.bgAlt
                            border.width: 1
                            border.color: Theme.border

                            Column {
                                id: aboutDetails
                                width: parent.width - 24
                                anchors.centerIn: parent
                                spacing: 6

                                InfoLine { label: "Window manager"; value: "Hyprland" }
                                InfoLine { label: "Shell"; value: "Quickshell" }
                                InfoLine { label: "Bar"; value: "Island + Waybar" }
                                InfoLine { label: "Themes"; value: "12 + wallpaper theme" }
                                InfoLine { label: "Font"; value: "JetBrains Mono" }
                                InfoLine { label: "Components"; value: "Island, Dock, OSD, Settings, Rofi, Wlogout" }
                            }
                        }
                    }

                    SectionLabel { text: "LINKS" }

                    Flow {
                        width: parent.width
                        spacing: 6

                        SettingChip {
                            text: "README"
                            onClicked: Quickshell.execDetached(["xdg-open", Theme.cfgRoot + "/README.md"])
                        }
                        SettingChip {
                            text: "Config folder"
                            onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/cleamshin-files-gui", Theme.cfgRoot])
                        }
                        SettingChip {
                            text: "Keybinds"
                            onClicked: win.go("keys")
                        }
                    }
                }
            }

            // ============ WALLPAPER ============
            Flickable {
                opacity: win.reveal && win.page === "wallpaper" ? 1 : 0
                visible: opacity > 0
                scale: win.reveal && win.page === "wallpaper" ? 1 : 0.92
                Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.05 } }
                transform: Translate {
                    x: win.pageOffset("wallpaper")
                    y: win.reveal && win.page === "wallpaper" ? 0 : 10
                    Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                    Behavior on y { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                }

                anchors.fill: parent
                contentWidth: width
                contentHeight: wallpaperCol.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: wallpaperCol
                    width: parent.width
                    spacing: 4

                    SectionLabel { text: "WALLPAPERS" }

                    WallpaperCarousel {
                        width: parent.width
                        height: 250
                        active: win.page === "wallpaper"
                    }

                    Text {
                        topPadding: 6
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: "Click a wallpaper to apply it. Swipe or scroll to browse."
                        font.family: win.uiFont
                        font.pixelSize: 8
                        color: Theme.muted
                    }
                }
            }
        }
    }

    component SectionLabel: Text {
        topPadding: 10
        bottomPadding: 2
        font.family: win.uiFont
        font.pixelSize: 8
        font.letterSpacing: 1.4
        color: Theme.muted
    }

    component CategoryRow: Rectangle {
        id: cat
        property string title: ""
        property int revealIndex: 0

        opacity: win.settingsOpen ? 1 : 0
        scale: win.settingsOpen ? (catHover.hovered ? 1.008 : 1.0) : 0.94
        transform: Translate {
            y: win.settingsOpen ? 0 : 12
            Behavior on y {
                SequentialAnimation {
                    PauseAnimation { duration: win.settingsOpen ? revealIndex * 45 : 0 }
                    NumberAnimation { duration: 320; easing.type: Easing.OutCubic }
                }
            }
        }
        Behavior on scale {
            SequentialAnimation {
                PauseAnimation { duration: win.settingsOpen ? revealIndex * 45 : 0 }
                NumberAnimation { duration: 340; easing.type: Easing.OutBack; easing.overshoot: 1.05 }
            }
        }
        Behavior on opacity {
            SequentialAnimation {
                PauseAnimation { duration: win.settingsOpen ? revealIndex * 45 : 0 }
                NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
            }
        }
        property string sub: ""
        property string glyph: "•"
        property color bubbleColor: Theme.accent
        signal clicked()

        width: parent.width
        height: 64
        radius: 20
        readonly property color hoverColor: Qt.rgba(
            Theme.bgAlt.r * 0.9 + Theme.fg.r * 0.1,
            Theme.bgAlt.g * 0.9 + Theme.fg.g * 0.1,
            Theme.bgAlt.b * 0.9 + Theme.fg.b * 0.1,
            1.0)
        color: catHover.hovered ? hoverColor : Theme.bgAlt
        Behavior on color { ColorAnimation { duration: 220; easing.type: Easing.OutQuint } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 14

            Text {
                text: cat.glyph
                font.family: win.uiFont
                font.pixelSize: 17
                color: Theme.muted
            }

            ColumnLayout {
                spacing: 1

                Text {
                    text: cat.title
                    font.family: win.uiFont
                    font.pixelSize: 13
                    color: Theme.fg
                }

                Text {
                    text: cat.sub
                    font.family: win.uiFont
                    font.pixelSize: 9
                    color: Theme.muted
                }
            }

            Item { Layout.fillWidth: true }
        }

        HoverHandler { id: catHover }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: cat.clicked()
        }
    }

    component SettingRow: Item {
        id: row
        property string title: ""
        property string sub: ""
        property string glyph: "•"
        property color bubbleColor: Theme.accent
        default property alias controls: holder.data

        width: parent.width
        implicitHeight: 56

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            spacing: 14

            Text {
                text: row.glyph
                font.family: win.uiFont
                font.pixelSize: 16
                color: Theme.muted
                Layout.preferredWidth: 20
                horizontalAlignment: Text.AlignHCenter
            }

            ColumnLayout {
                spacing: 0

                Text {
                    text: row.title
                    font.family: win.uiFont
                    font.pixelSize: 12
                    color: Theme.fg
                }

                Text {
                    text: row.sub
                    visible: row.sub.length > 0
                    font.family: win.uiFont
                    font.pixelSize: 9
                    color: Theme.muted
                }
            }

            Item { Layout.fillWidth: true }

            RowLayout {
                id: holder
                spacing: 4
            }
        }
    }

    component InfoLine: Item {
        id: line
        property string label: ""
        property string value: ""
        property real labelSize: 8
        property real valueSize: 9
        property real rowHeight: 16

        width: parent.width
        height: line.rowHeight

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: line.label
            font.family: win.uiFont
            font.pixelSize: line.labelSize
            color: Theme.muted
        }

        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width * 0.7
            horizontalAlignment: Text.AlignRight
            text: line.value
            elide: Text.ElideRight
            font.family: win.uiFont
            font.pixelSize: line.valueSize
            color: Theme.fg
        }
    }
}
