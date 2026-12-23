import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

// Cleamshin island: a floating Dynamic-Island style top bar.
// The window spans the top of the screen, but only the island itself
// receives input thanks to `mask`.
PanelWindow {
    id: bar

    property var modelData
    screen: modelData

    // collapsed | media | dashboard | devices | cpu | control
    property string mode: "collapsed"
    readonly property bool expanded: mode !== "collapsed"
    readonly property bool separated: Theme.islandShape === "separated"
    readonly property bool atBottom: Theme.islandPosition === "bottom"
    readonly property bool vertical: Theme.islandPosition === "left" || Theme.islandPosition === "right"
    readonly property bool onLeft: Theme.islandPosition === "left"
    readonly property bool compact: Theme.islandSize === "compact"
    readonly property bool controlMode: mode === "control"
    readonly property bool verticalCollapsed: vertical && !expanded
    readonly property real islandWidth: appMenuOpen ? 0 : (verticalCollapsed ? 44 : (controlMode ? 380 : (expanded ? (compact ? 680 : 720) : (compact ? 520 : 560))))
    readonly property real islandHeight: appMenuOpen ? 0 : (verticalCollapsed ? (compact ? 360 : 410) : (controlMode ? 560 : (expanded ? (compact ? 330 : 340) : 36)))

    // Hidden while the app menu (rofi) is open.
    property bool appMenuOpen: false

    Connections {
        target: Theme
        function onMenuToggleRequested() {
            bar.toggle("control");
        }
        function onIslandPageRequested(page) {
            bar.mode = page;
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "openlayer" && event.data === "rofi") {
                bar.appMenuOpen = true;
                bar.collapse();
            } else if (event.name === "closelayer" && event.data === "rofi") {
                bar.appMenuOpen = false;
            }
        }
    }

    // The control center menu opens on the right; other tabs stay centered.
    property real sideOffset: expanded && mode === "control"
                               ? Math.max(0, (width - 380) / 2 - 8)
                               : 0
    Behavior on sideOffset { NumberAnimation { duration: 380; easing.type: Easing.OutQuint } }

    // Ignore stray clicks for a moment after the island moves or changes shape.
    property bool inputGuard: false

    Timer {
        id: inputGuardTimer
        interval: 450
        onTriggered: bar.inputGuard = false
    }

    Connections {
        target: Theme
        function onIslandPositionChanged() {
            bar.inputGuard = true;
            inputGuardTimer.restart();
        }
        function onIslandShapeChanged() {
            bar.inputGuard = true;
            inputGuardTimer.restart();
        }
    }

    function toggle(m) {
        if (inputGuard)
            return;
        // In separated mode the island always opens the menu.
        if (separated)
            m = "control";
        mode = (mode === m) ? "collapsed" : m;
    }

    function collapse() {
        mode = "collapsed";
    }

    anchors {
        top: bar.vertical ? true : !bar.atBottom
        bottom: bar.vertical ? true : bar.atBottom
        left: bar.vertical ? bar.onLeft : true
        right: bar.vertical ? !bar.onLeft : true
    }

    implicitWidth: bar.vertical ? (bar.controlMode ? 580 : (bar.expanded ? 760 : 430)) : 0
    implicitHeight: bar.controlMode ? 580 : 430
    exclusiveZone: 52
    exclusionMode: ExclusionMode.Normal
    color: "transparent"
    // With Waybar as the backend, the island only appears for its menu.
    visible: Theme.barBackend === "island" || expanded
    focusable: expanded
    aboveWindows: true

    // The input region follows the *target* size, not the animated one, so
    // the mask is not rebuilt on every animation frame.
    mask: Region {
        id: maskRegion
        item: islandMask
        radius: bar.verticalCollapsed ? 20 : 18
    }

    Item {
        id: islandMask
        x: bar.vertical
           ? (bar.onLeft ? 6 : parent.width - width - 6)
           : (parent.width - width) / 2 + bar.sideOffset
        y: bar.vertical
           ? (parent.height - height) / 2
           : (bar.atBottom ? parent.height - height - 6 : 6)
        Behavior on x { NumberAnimation { duration: 380; easing.type: Easing.OutQuint } }
        Behavior on y { NumberAnimation { duration: 380; easing.type: Easing.OutQuint } }
        width: bar.islandWidth
        height: bar.islandHeight
        opacity: bar.appMenuOpen ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    }

    // The region does not track item geometry on its own.
    Connections {
        target: islandMask
        function onXChanged() { maskRegion.changed(); }
        function onYChanged() { maskRegion.changed(); }
        function onWidthChanged() { maskRegion.changed(); }
        function onHeightChanged() { maskRegion.changed(); }
    }

    Rectangle {
        id: island

        x: bar.vertical
           ? (bar.onLeft ? 6 : parent.width - width - 6)
           : (parent.width - width) / 2 + bar.sideOffset
        y: bar.vertical
           ? (parent.height - height) / 2
           : (bar.atBottom ? parent.height - height - 6 : 6)
        Behavior on x { NumberAnimation { duration: 380; easing.type: Easing.OutQuint } }
        Behavior on y { NumberAnimation { duration: 380; easing.type: Easing.OutQuint } }

        focus: bar.expanded
        Keys.onEscapePressed: bar.collapse()

        width: bar.islandWidth
        height: bar.islandHeight
        opacity: bar.appMenuOpen ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        radius: bar.expanded ? 22 : (bar.verticalCollapsed ? 20 : 18)
        color: bar.separated && !bar.expanded ? "transparent" : Theme.surface
        border.width: bar.separated && !bar.expanded ? 0 : 1
        border.color: bar.expanded ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.35) : Theme.border

        // Springy, Caelestia-style morphing
        // One coordinated, silky ease-out for the whole morph.
        Behavior on width { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.25 } }
        Behavior on height { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }
        Behavior on radius { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
        Behavior on border.color { ColorAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 800; easing.type: Easing.OutQuint } }

        clip: true

        // Fluent top highlight
        Rectangle {
            visible: !bar.verticalCollapsed
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                topMargin: 1
                leftMargin: 22
                rightMargin: 22
            }
            height: 1
            color: Qt.rgba(1, 1, 1, 0.10)
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 3
            spacing: 0
            visible: !bar.verticalCollapsed

            // ---------------- header ----------------
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 30
                spacing: 4
                visible: !bar.controlMode

                Segment {
                    Layout.leftMargin: 2
                    separated: bar.separated && !bar.expanded

                    IslandButton {
                        id: launcher
                        onClicked: Quickshell.execDetached([Theme.cfgRoot + "/rofi/launch.sh"])

                        Image {
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            source: "file://" + Theme.cfgRoot + "/assets/logo.png"
                            sourceSize.width: 32
                            sourceSize.height: 32
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            opacity: launcher.hovered ? 1.0 : 0.85
                            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        }
                    }

                    Workspaces {
                        Layout.leftMargin: 4
                        Layout.alignment: Qt.AlignVCenter
                        screen: bar.screen
                        onSelected: bar.collapse()
                    }
                }

                Item { Layout.fillWidth: true }

                Segment {
                    separated: bar.separated && !bar.expanded
                    Clock { onClicked: bar.toggle("dashboard") }
                }

                Item { Layout.fillWidth: true }

                Segment {
                    separated: bar.separated && !bar.expanded

                    StatChip {
                        label: "CPU"
                        value: SysInfo.ghz.toFixed(2) + "G"
                        onClicked: bar.toggle("cpu")
                    }

                    StatChip {
                        label: "RAM"
                        value: SysInfo.ramUsed.toFixed(1) + "G"
                        dotColor: Theme.accent2
                        onClicked: bar.toggle("dashboard")
                    }
                }

                Segment {
                    Layout.rightMargin: 2
                    separated: bar.separated && !bar.expanded

                    IslandButton {
                        id: controlButton
                        active: bar.mode === "control"
                    z: bar.mode === "control" ? 1 : 0
                        onClicked: bar.toggle("control")

                        Column {
                            anchors.centerIn: parent
                            spacing: 2.5

                            Repeater {
                                model: [4, 9, 6]

                                delegate: Rectangle {
                                    required property var modelData
                                    width: 12
                                    height: 1.5
                                    radius: 1
                                    color: controlButton.hovered || controlButton.active ? Theme.accent : Theme.muted

                                    Rectangle {
                                        width: 3.5
                                        height: 3.5
                                        radius: 2
                                        x: modelData - width / 2 + 1
                                        y: -1
                                        color: parent.color
                                    }
                                }
                            }
                        }
                    }

                    IslandButton {
                        id: lockButton
                        implicitWidth: 28
                        onClicked: Quickshell.execDetached([Theme.cfgRoot + "/hypr/scripts/lock.sh"])

                        LockGlyph {
                            anchors.centerIn: parent
                            width: 13
                            height: 13
                            color: lockButton.hovered ? Theme.accent : Theme.muted
                        }
                    }

                    IslandButton {
                        id: powerButton
                        implicitWidth: 30
                        active: bar.mode === "control"
                        onClicked: bar.toggle("control")

                        PowerGlyph {
                            anchors.centerIn: parent
                            width: 13
                            height: 13
                            color: powerButton.hovered || powerButton.active ? Theme.accent : Theme.muted
                        }
                    }
                }
            }

            // ---------------- tabs ----------------
            Item {
                visible: !bar.separated && !bar.controlMode
                Layout.fillWidth: true
                Layout.preferredHeight: 24
                Layout.leftMargin: 6
                Layout.rightMargin: 6

                readonly property var tabIds: ["media", "dashboard", "devices", "cpu"]
                readonly property int activeIndex: tabIds.indexOf(bar.mode)

                Rectangle {
                    id: tabIndicator
                    height: 22
                    anchors.verticalCenter: parent.verticalCenter
                    radius: 7
                    color: Theme.accentSoft
                    border.width: 1
                    border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)
                    visible: parent.activeIndex >= 0
                    x: {
                        if (parent.activeIndex < 0)
                            return 0;
                        const it = tabRepeater.itemAt(parent.activeIndex);
                        return it ? it.x : 0;
                    }
                    width: {
                        if (parent.activeIndex < 0)
                            return 0;
                        const it = tabRepeater.itemAt(parent.activeIndex);
                        return it ? it.width : 0;
                    }
                    Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
                    Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                }

                RowLayout {
                    anchors.fill: parent
                    spacing: 4

                    Repeater {
                        id: tabRepeater
                        model: [
                            { id: "media", label: "Media" },
                            { id: "dashboard", label: "Dashboard" },
                            { id: "devices", label: "Devices" },
                            { id: "cpu", label: "CPU & GPU" },
                        { id: "widgets", label: "Widgets" },
                        { id: "files", label: "Files" },
                        ]

                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            height: 22
                            radius: 7
                            color: "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                font.family: Theme.fontFamily
                                font.pixelSize: 8
                                font.weight: bar.mode === modelData.id ? Font.DemiBold : Font.Normal
                                color: bar.mode === modelData.id ? Theme.accent : Theme.muted
                                Behavior on color { ColorAnimation { duration: 180 } }
                            }

                            HoverHandler {
                                id: tabHover
                                cursorShape: Qt.PointingHandCursor
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: bar.mode = modelData.id
                            }
                        }
                    }
                }
            }

            // ---------------- tab content ----------------
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                Media {
                    anchors.fill: parent
                    anchors.margins: 8
                    active: bar.mode === "media"
                    z: bar.mode === "media" ? 1 : 0
                    scale: bar.mode === "media" ? 1 : 0.985
                    Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1] } }
                    transform: Translate {
                        x: {
                            const order = ["media", "dashboard", "devices", "cpu", "widgets", "files", "control"];
                            const current = order.indexOf(bar.mode);
                            const mine = order.indexOf("media");
                            if (current < 0 || current === mine)
                                return 0;
                            return mine < current ? -32 : 32;
                        }
                        y: bar.mode === "media" ? 0 : 6
                        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutQuart } }
                        Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1] } }
                    }
                    opacity: bar.mode === "media" ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: bar.expanded ? 200 : 140; easing.type: Easing.OutCubic } }
                }

                Dashboard {
                    anchors.fill: parent
                    anchors.margins: 8
                    active: bar.mode === "dashboard"
                    z: bar.mode === "dashboard" ? 1 : 0
                    scale: bar.mode === "dashboard" ? 1 : 0.985
                    Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1] } }
                    transform: Translate {
                        x: {
                            const order = ["media", "dashboard", "devices", "cpu", "widgets", "files", "control"];
                            const current = order.indexOf(bar.mode);
                            const mine = order.indexOf("dashboard");
                            if (current < 0 || current === mine)
                                return 0;
                            return mine < current ? -32 : 32;
                        }
                        y: bar.mode === "dashboard" ? 0 : 6
                        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutQuart } }
                        Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1] } }
                    }
                    opacity: bar.mode === "dashboard" ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: bar.expanded ? 200 : 140; easing.type: Easing.OutCubic } }
                }

                DevicesTab {
                    anchors.fill: parent
                    anchors.margins: 8
                    active: bar.mode === "devices"
                    z: bar.mode === "devices" ? 1 : 0
                    scale: bar.mode === "devices" ? 1 : 0.985
                    Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1] } }
                    transform: Translate {
                        x: {
                            const order = ["media", "dashboard", "devices", "cpu", "widgets", "files", "control"];
                            const current = order.indexOf(bar.mode);
                            const mine = order.indexOf("devices");
                            if (current < 0 || current === mine)
                                return 0;
                            return mine < current ? -32 : 32;
                        }
                        y: bar.mode === "devices" ? 0 : 6
                        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutQuart } }
                        Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1] } }
                    }
                    opacity: bar.mode === "devices" ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: bar.expanded ? 200 : 140; easing.type: Easing.OutCubic } }
                }

                CpuGpu {
                    anchors.fill: parent
                    anchors.margins: 8
                    active: bar.mode === "cpu"
                    z: bar.mode === "cpu" ? 1 : 0
                    scale: bar.mode === "cpu" ? 1 : 0.985
                    Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1] } }
                    transform: Translate {
                        x: {
                            const order = ["media", "dashboard", "devices", "cpu", "widgets", "files", "control"];
                            const current = order.indexOf(bar.mode);
                            const mine = order.indexOf("cpu");
                            if (current < 0 || current === mine)
                                return 0;
                            return mine < current ? -32 : 32;
                        }
                        y: bar.mode === "cpu" ? 0 : 6
                        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutQuart } }
                        Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1] } }
                    }
                    opacity: bar.mode === "cpu" ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: bar.expanded ? 200 : 140; easing.type: Easing.OutCubic } }
                }

                WidgetsTab {
                    anchors.fill: parent
                    anchors.margins: 8
                    active: bar.mode === "widgets"
                    z: bar.mode === "widgets" ? 1 : 0
                    scale: bar.mode === "widgets" ? 1 : 0.985
                    Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1] } }
                    transform: Translate {
                        x: {
                            const order = ["media", "dashboard", "devices", "cpu", "widgets", "files", "control"];
                            const current = order.indexOf(bar.mode);
                            const mine = order.indexOf("widgets");
                            if (current < 0 || current === mine)
                                return 0;
                            return mine < current ? -32 : 32;
                        }
                        y: bar.mode === "widgets" ? 0 : 6
                        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutQuart } }
                        Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1] } }
                    }
                    opacity: bar.mode === "widgets" ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: bar.expanded ? 200 : 140; easing.type: Easing.OutCubic } }
                }

                FilesTab {
                    anchors.fill: parent
                    anchors.margins: 8
                    active: bar.mode === "files"
                    z: bar.mode === "files" ? 1 : 0
                    scale: bar.mode === "files" ? 1 : 0.985
                    Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1] } }
                    transform: Translate {
                        x: {
                            const order = ["media", "dashboard", "devices", "cpu", "widgets", "files", "control"];
                            const current = order.indexOf(bar.mode);
                            const mine = order.indexOf("files");
                            if (current < 0 || current === mine)
                                return 0;
                            return mine < current ? -32 : 32;
                        }
                        y: bar.mode === "files" ? 0 : 6
                        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutQuart } }
                        Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1] } }
                    }
                    opacity: bar.mode === "files" ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: bar.expanded ? 200 : 140; easing.type: Easing.OutCubic } }
                }

                WallpaperCarousel {
                    anchors.fill: parent
                    anchors.margins: 8
                    active: bar.mode === "wallpaper"
                    z: bar.mode === "wallpaper" ? 1 : 0
                    opacity: bar.mode === "wallpaper" ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                }

                ThemeCarousel {
                    anchors.fill: parent
                    anchors.margins: 8
                    active: bar.mode === "theme"
                    z: bar.mode === "theme" ? 1 : 0
                    opacity: bar.mode === "theme" ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                }

                ControlCenter {
                    anchors.fill: parent
                    anchors.margins: 8
                    scale: bar.mode === "control" ? 1 : 0.985
                    Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1] } }
                    transform: Translate {
                        x: {
                            const order = ["media", "dashboard", "devices", "cpu", "widgets", "files", "control"];
                            const current = order.indexOf(bar.mode);
                            const mine = order.indexOf("control");
                            if (current < 0 || current === mine)
                                return 0;
                            return mine < current ? -32 : 32;
                        }
                        y: bar.mode === "control" ? 0 : 6
                        Behavior on x { NumberAnimation { duration: 300; easing.type: Easing.OutQuart } }
                        Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: [0.05, 0.7, 0.1, 1] } }
                    }
                    opacity: bar.mode === "control" ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: bar.expanded ? 200 : 140; easing.type: Easing.OutCubic } }
                    onThemeRequested: bar.burstTheme(name, sceneX, sceneY)
                    onCloseRequested: bar.collapse()
                }
            }
        }

        // Vertical collapsed layout, used when the island sits on the left/right.
        ColumnLayout {
            id: verticalHeader
            anchors.fill: parent
            anchors.margins: 7
            spacing: 6
            visible: bar.verticalCollapsed

            IslandButton {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 28
                implicitHeight: 28
                onClicked: Quickshell.execDetached([Theme.cfgRoot + "/rofi/launch.sh"])

                Image {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    source: "file://" + Theme.cfgRoot + "/assets/logo.png"
                    sourceSize.width: 32
                    sourceSize.height: 32
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: 18
                height: 1
                color: Theme.border
            }

            Item {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 6
                Layout.preferredHeight: wsVertical.width

                Workspaces {
                    id: wsVertical
                    x: 6
                    rotation: 90
                    transformOrigin: Item.TopLeft
                    screen: bar.screen
                    onSelected: bar.collapse()
                }
            }

            Clock {
                Layout.alignment: Qt.AlignHCenter
                vertical: true
                onClicked: bar.toggle("dashboard")
            }

            Item { Layout.fillHeight: true }

            IslandButton {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                onClicked: bar.toggle("control")

                Column {
                    anchors.centerIn: parent
                    spacing: 2

                    Repeater {
                        model: [4, 9, 6]

                        delegate: Rectangle {
                            required property var modelData
                            width: 12
                            height: 1.5
                            radius: 1
                            color: Theme.muted

                            Rectangle {
                                width: 3.5
                                height: 3.5
                                radius: 2
                                x: modelData - width / 2 + 1
                                y: -1
                                color: parent.color
                            }
                        }
                    }
                }
            }
        }

        // Circular theme-transition ripple
        Rectangle {
            id: themeRipple
            z: 100

            property real originX: 0
            property real originY: 0
            property color rippleColor: Theme.accent

            x: originX - width / 2
            y: originY - height / 2
            width: 100
            height: 100
            radius: 50
            scale: 0
            transformOrigin: Item.Center
            opacity: 0
            visible: rippleAnim.running || opacity > 0
            color: rippleColor

            ParallelAnimation {
                id: rippleAnim
                NumberAnimation {
                    target: themeRipple
                    property: "scale"
                    from: 0
                    to: (Math.sqrt(island.width * island.width + island.height * island.height) * 2) / 100
                    duration: 950
                    easing.type: Easing.OutQuart
                }
                SequentialAnimation {
                    NumberAnimation {
                        target: themeRipple
                        property: "opacity"
                        from: 0.30
                        to: 0.30
                        duration: 350
                    }
                    NumberAnimation {
                        target: themeRipple
                        property: "opacity"
                        to: 0
                        duration: 600
                        easing.type: Easing.InCubic
                    }
                }
            }

            function burst(px, py, c) {
                originX = px;
                originY = py;
                rippleColor = c;
                rippleAnim.restart();
            }
        }
    }

    property bool themeBurstGuard: false

    Timer {
        id: themeBurstGuardTimer
        interval: 900
        onTriggered: bar.themeBurstGuard = false
    }

    function rippleTheme(name, px, py) {
        const c = Theme.accents[name] !== undefined ? Theme.accents[name] : Theme.accent;
        themeRipple.burst(px, py, c);
    }

    function burstTheme(name, sceneX, sceneY) {
        const p = island.mapFromItem(null, sceneX, sceneY);
        rippleTheme(name, p.x, p.y);
        bar.themeBurstGuard = true;
        themeBurstGuardTimer.restart();
        Quickshell.execDetached([Theme.cfgRoot + "/hypr/scripts/theme-set.sh", name]);
    }

    // Theme changed from anywhere (rofi picker, script, file): ripple too.
    Connections {
        target: Theme
        function onThemeNameChanged() {
            if (bar.themeBurstGuard)
                return;
            bar.themeBurstGuard = true;
            themeBurstGuardTimer.restart();
            bar.rippleTheme(Theme.themeName, island.width / 2, 18);
        }
    }
}
