import QtQuick
import Quickshell.Hyprland

// Compact workspace dots. The focused workspace grows into a pill.
Row {
    id: root
    property var screen: null
    signal selected(int id)
    spacing: 3

    function activeWsId() {
        const mon = root.screen ? Hyprland.monitorFor(root.screen) : null;
        if (mon && mon.activeWorkspace)
            return mon.activeWorkspace.id;
        return Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1;
    }

    function focusWorkspace(id) {
        if (Hyprland.usingLua)
            Hyprland.dispatch("hl.dsp.focus({ workspace = " + id + " })");
        else
            Hyprland.dispatch("workspace " + id);
        root.selected(id);
    }

    Repeater {
        model: Theme.workspaceCount

        delegate: Rectangle {
            id: dot
            required property int index
            readonly property int wsId: index + 1
            readonly property var ws: Hyprland.workspaces.values.find(w => w.id === wsId)
            readonly property bool occupied: ws !== undefined && ws !== null
                                               && ws.lastIpcObject !== undefined && ws.lastIpcObject !== null
                                               && (ws.lastIpcObject.windows || 0) > 0
            readonly property bool active: root.activeWsId() === wsId

            width: active ? 16 : 6
            height: 6
            radius: 3
            color: active ? Theme.accent : occupied ? Theme.muted : Theme.track
            scale: dotHover.hovered ? 1.3 : 1

            HoverHandler { id: dotHover }
            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.focusWorkspace(dot.wsId)
            }
        }
    }
}
