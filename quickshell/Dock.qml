import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import Quickshell.Io

// Floating macOS-style dock at the bottom of the screen.
// Pin/unpin an app by right-clicking its icon.
PanelWindow {
    id: dock

    property var modelData
    screen: modelData

    anchors {
        bottom: true
        left: true
        right: true
    }

    implicitHeight: 170
    // Reserve space so windows never slide under the dock.
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: Theme.dockEnabled ? 62 : 0
    color: "transparent"
    focusable: false
    aboveWindows: true
    visible: Theme.dockEnabled

    // Hide the whole dock while the active workspace has windows
    // (unless the pin menu is up). Refreshed on Hyprland window events.
    property int activeWsWindows: 0
    readonly property bool windowsOpen: activeWsWindows > 0

    Process {
        id: clientsProc
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            id: clientsOut
            onStreamFinished: {
                try {
                    const clients = JSON.parse(clientsOut.text);
                    const mon = Hyprland.monitorFor(dock.screen);
                    const wsId = mon && mon.activeWorkspace ? mon.activeWorkspace.id : null;
                    if (wsId !== null)
                        dock.activeWsWindows = clients.filter(c => c.workspace && c.workspace.id === wsId).length;
                } catch (e) {
                }
            }
        }
    }

    Timer {
        id: clientsRefresh
        interval: 250
        onTriggered: clientsProc.running = true
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const names = ["openwindow", "closewindow", "movewindowv2", "workspace", "workspacev2", "moveworkspacev2", "createworkspace", "destroyworkspace"];
            if (names.includes(event.name))
                clientsRefresh.restart();
        }
    }

    Component.onCompleted: clientsProc.running = true
    readonly property bool hidden: Theme.dockAutohide && windowsOpen && !menuOpen
    readonly property bool large: Theme.dockSize === "large"

    property string menuApp: ""
    property real menuAnchorX: 0
    readonly property bool menuOpen: menuApp.length > 0

    function openMenu(id, anchorX) {
        menuApp = id;
        menuAnchorX = anchorX;
    }

    function closeMenu() {
        menuApp = "";
    }

    function entryFor(id) {
        const apps = DesktopEntries.applications.values;
        const wanted = id.toLowerCase();
        return apps.find(e => e.id.toLowerCase() === wanted + ".desktop")
            || apps.find(e => e.id.toLowerCase().startsWith(wanted + "."))
            || apps.find(e => (e.startupClass || "").toLowerCase() === wanted)
            || apps.find(e => (e.name || "").toLowerCase() === wanted)
            || null;
    }

    readonly property var runningIds: {
        const ids = [];
        for (const toplevel of Hyprland.toplevels.values) {
            const id = (toplevel.appId || "").toLowerCase();
            if (id.length > 0 && !ids.includes(id))
                ids.push(id);
        }
        return ids;
    }

    // Pinned apps first, then anything currently running.
    readonly property var dockApps: {
        const list = Theme.pinnedApps.slice();
        for (const id of runningIds) {
            if (!list.includes(id))
                list.push(id);
        }
        return list;
    }

    function running(id) {
        return runningIds.includes((id || "").toLowerCase());
    }

    // Only the dock pill (and the pin popup) receive input.
    mask: Region {
        id: dockMask
        item: dockBg
        radius: 18

        Region {
            item: dock.menuOpen ? menuCard : emptyItem
        }
    }

    Item {
        id: emptyItem
        width: 0
        height: 0
    }

    Connections {
        target: dockBg
        function onXChanged() { dockMask.changed(); }
        function onYChanged() { dockMask.changed(); }
        function onWidthChanged() { dockMask.changed(); }
        function onHeightChanged() { dockMask.changed(); }
    }

    Connections {
        target: menuCard
        function onXChanged() { dockMask.changed(); }
        function onYChanged() { dockMask.changed(); }
        function onWidthChanged() { dockMask.changed(); }
        function onHeightChanged() { dockMask.changed(); }
    }

    Connections {
        target: dock
        function onMenuOpenChanged() { dockMask.changed(); }
    }

    // ---- dock pill ----
    Rectangle {
        id: dockBg

        x: (parent.width - width) / 2
        y: dock.hidden ? parent.height + 20
                        : parent.height - height - (Theme.islandPosition === "bottom" ? 58 : 8)
        Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }

        width: row.implicitWidth + 28
        height: dock.large ? 64 : 56
        radius: height / 2
        color: Theme.surface
        border.width: 1
        border.color: Theme.border

        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 2

            Repeater {
                model: dock.dockApps

                delegate: Item {
                    id: appItem
                    required property string modelData
                    readonly property var entry: dock.entryFor(modelData)
                    readonly property bool isRunning: dock.running(modelData)

                    width: dock.large ? 50 : 44
                    height: width

                    // Material You tonal surface behind the icon
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width - 2
                        height: width
                        radius: width / 2
                        color: hover.hovered ? Theme.hover : (appItem.isRunning ? Theme.accentSoft : "transparent")
                        Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    }

                    Image {
                        anchors.centerIn: parent
                        width: dock.large ? 31 : 27
                        height: width
                        sourceSize.width: dock.large ? 64 : 56
                        sourceSize.height: dock.large ? 64 : 56
                        smooth: true
                        fillMode: Image.PreserveAspectFit
                        scale: appMouse.pressed ? 0.88 : (hover.hovered ? 1.1 : 1)
                        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
                        source: {
                            const iconName = appItem.entry && appItem.entry.icon ? appItem.entry.icon : appItem.modelData;
                            if (!iconName)
                                return "";
                            const path = Quickshell.iconPath(iconName, true);
                            if (path.length === 0)
                                return "";
                            return path.includes("://") ? path : "file://" + path;
                        }
                    }

                    // Android-style running indicator
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 1
                        width: appItem.isRunning ? 16 : 4
                        height: 3
                        radius: 1.5
                        color: Theme.accent
                        opacity: appItem.isRunning ? 1 : 0
                        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }
                        Behavior on opacity { NumberAnimation { duration: 180 } }
                    }

                    HoverHandler {
                        id: hover
                        cursorShape: Qt.PointingHandCursor
                    }

                    MouseArea {
                        id: appMouse
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton) {
                                dock.openMenu(appItem.modelData, row.x + appItem.x + appItem.width / 2);
                            } else {
                                dock.closeMenu();
                                if (appItem.isRunning) {
                                    if (Hyprland.usingLua)
                                        Hyprland.dispatch('hl.dsp.focus({ window = "class:' + appItem.modelData + '" })');
                                    else
                                        Hyprland.dispatch("focuswindow class:" + appItem.modelData);
                                } else if (appItem.entry) {
                                    appItem.entry.execute();
                                } else {
                                    // No desktop entry: try the app id as a command.
                                    Quickshell.execDetached([appItem.modelData]);
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- pin / unpin popup ----
    Rectangle {
        id: menuCard

        width: 184
        height: 64
        radius: 20
        color: Theme.surface
        border.width: 1
        border.color: Theme.border

        visible: dock.menuOpen
        x: Math.max(8, Math.min(dock.width - width - 8, dockBg.x + dock.menuAnchorX - width / 2))
        y: dockBg.y - height - 6
        opacity: dock.menuOpen ? 1 : 0
        scale: dock.menuOpen ? 1 : 0.94
        Behavior on opacity { NumberAnimation { duration: 140 } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

        Column {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 6

            Text {
                width: parent.width
                text: {
                    const e = dock.entryFor(dock.menuApp);
                    return e ? e.name : dock.menuApp;
                }
                font.family: Theme.fontFamily
                font.pixelSize: 9
                font.weight: Font.DemiBold
                color: Theme.fg
                elide: Text.ElideRight
            }

            Rectangle {
                width: 76
                height: 24
                radius: 12
                color: pinHover.hovered ? Theme.pressed : Theme.hover
                Behavior on color { ColorAnimation { duration: 140 } }

                Text {
                    anchors.centerIn: parent
                    text: Theme.pinnedApps.includes(dock.menuApp) ? "Unpin" : "Pin"
                    font.family: Theme.fontFamily
                    font.pixelSize: 8
                    color: Theme.accent
                }

                HoverHandler { id: pinHover }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Theme.setPinned(dock.menuApp, !Theme.pinnedApps.includes(dock.menuApp));
                        dock.closeMenu();
                    }
                }
            }
        }
    }

}
