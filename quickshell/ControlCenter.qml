import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// Control center - narrow, tall panel (Windows 8 Charms style).
Item {
    id: root

    property bool wifiOn: false
    property bool wifiAvailable: false
    property bool btOn: false
    property bool btAvailable: false
    property bool nightOn: false
    property bool nightAvailable: false
    property bool caffeineOn: false
    property bool dndOn: false
    property bool dndAvailable: false
    readonly property bool gameMode: Theme.gameMode
    property real brightness: 0
    property bool brightnessAvailable: false

    signal themeRequested(string name, real sceneX, real sceneY)
    signal closeRequested()

    readonly property var audio: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null

    PwObjectTracker {
        objects: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : []
    }

    function parseStatus(text) {
        const out = {};
        for (const line of text.split("\n")) {
            for (const part of line.trim().split(" ")) {
                const i = part.indexOf("=");
                if (i > 0)
                    out[part.slice(0, i)] = part.slice(i + 1);
            }
        }
        wifiAvailable = out.wifiAvailable === "1";
        wifiOn = out.wifi === "1";
        btAvailable = out.btAvailable === "1";
        btOn = out.bt === "1";
        nightAvailable = out.nightAvailable === "1";
        nightOn = out.night === "1";
        caffeineOn = out.caffeine === "1";
        dndAvailable = out.dndAvailable === "1";
        dndOn = out.dnd === "1";
    }

    function toggleService(kind) {
        toggleProc.running = false;
        toggleProc.command = ["bash", Theme.cfgRoot + "/hypr/scripts/toggles.sh", kind];
        toggleProc.running = true;
    }

    function runPower(action) {
        if (action === "settings") {
            Quickshell.execDetached(["qs", "ipc", "-c", "cleamshin", "call", "cleamshin", "toggleSettings"]);
            return;
        }
        if (action === "lock")
            Quickshell.execDetached([Theme.cfgRoot + "/hypr/scripts/lock.sh"]);
        else
            Quickshell.execDetached([Theme.cfgRoot + "/hypr/scripts/power.sh", action]);
    }

    Process {
        id: statusProc
        command: ["bash", Theme.cfgRoot + "/hypr/scripts/toggles.sh", "status"]
        stdout: StdioCollector {
            id: statusOut
            onStreamFinished: root.parseStatus(statusOut.text)
        }
    }

    Timer {
        interval: 4000
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            // Never let a stuck status command block the toggles forever.
            statusProc.running = false;
            statusProc.running = true;
        }
    }

    Process {
        id: toggleProc
        onExited: refreshTimer.restart()
    }

    Timer {
        id: refreshTimer
        interval: 500
        onTriggered: statusProc.running = true
    }

    Process {
        id: brightnessGet
        command: ["bash", "-c", "brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%'"]
        stdout: StdioCollector {
            id: brightnessOut
            onStreamFinished: {
                const v = parseInt(brightnessOut.text.trim());
                root.brightnessAvailable = !isNaN(v);
                if (!isNaN(v))
                    root.brightness = v / 100;
            }
        }
    }

    Process {
        id: brightnessSet
        command: ["bash", "-c", "brightnessctl set " + Math.round(root.brightness * 100) + "%"]
    }

    Timer {
        id: brightnessDebounce
        interval: 120
        onTriggered: brightnessSet.running = true
    }

    Timer {
        interval: 200
        running: true
        triggeredOnStart: true
        onTriggered: brightnessGet.running = true
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        // Panel header
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 26

            Text {
                text: "Control center"
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
                color: Theme.fg
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                width: 24
                height: 24
                radius: 12
                color: closeHover.hovered ? Theme.pressed : Theme.hover

                Text {
                    anchors.centerIn: parent
                    text: "×"
                    font.pixelSize: 14
                    color: Theme.fg
                }

                HoverHandler { id: closeHover }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeRequested()
                }
            }
        }

        // Connectivity (quick-setting tiles)
        CCard {
            Layout.fillWidth: true
            Layout.preferredHeight: 156

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6

                Text {
                    text: "Connectivity"
                    font.family: Theme.fontFamily
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                    color: Theme.fg
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 2
                    columnSpacing: 6
                    rowSpacing: 6

                    ToggleTile {
                        available: root.wifiAvailable
                        label: "Wi-Fi"
                        sub: root.wifiOn ? "On" : (root.wifiAvailable ? "Off" : "Unavailable")
                        active: root.wifiOn
                        onToggled: root.toggleService("wifi")
                    }

                    ToggleTile {
                        available: root.btAvailable
                        label: "Bluetooth"
                        sub: root.btOn ? "On" : (root.btAvailable ? "Off" : "Unavailable")
                        active: root.btOn
                        onToggled: root.toggleService("bt")
                    }

                    ToggleTile {
                        visible: root.nightAvailable
                        label: "Night light"
                        sub: root.nightOn ? "Warm" : "Off"
                        active: root.nightOn
                        onToggled: root.toggleService("nightlight")
                    }

                    ToggleTile {
                        label: "Game mode"
                        sub: root.gameMode ? "On" : "Off"
                        active: root.gameMode
                        onToggled: Quickshell.execDetached([Theme.cfgRoot + "/hypr/scripts/game-mode.sh", "toggle"])
                    }

                    ToggleTile {
                        label: "Caffeine"
                        sub: root.caffeineOn ? "Awake" : "Off"
                        active: root.caffeineOn
                        onToggled: root.toggleService("caffeine")
                    }

                    ToggleTile {
                        available: root.dndAvailable
                        label: "Do not disturb"
                        sub: root.dndOn ? "On" : (root.dndAvailable ? "Off" : "Unavailable")
                        active: root.dndOn
                        onToggled: root.toggleService("dnd")
                    }
                }
            }
        }

        // Display + sound
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 96
            spacing: 8

            CCard {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 2

                    Text {
                        text: "Display"
                        font.family: Theme.fontFamily
                        font.pixelSize: 8
                        color: Theme.fg
                    }

                    Text {
                        text: root.brightnessAvailable ? Math.round(root.brightness * 100) + "%" : "--"
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                        color: Theme.accent2
                    }

                    Item { Layout.fillHeight: true }

                    Slider {
                        Layout.fillWidth: true
                        trackHeight: 6
                        thumbSize: 12
                        value: root.brightness
                        activeColor: Theme.accent2
                        onMoved: (v) => {
                            root.brightness = v;
                            brightnessDebounce.restart();
                        }
                    }
                }
            }

            CCard {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: "Sound"
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            font.weight: Font.DemiBold
                            color: Theme.fg
                        }

                        Item { Layout.fillWidth: true }

                        OsdIcon {
                            width: 13
                            height: 13
                            kind: "volume"
                            muted: root.audio ? root.audio.muted : false
                            color: root.audio && root.audio.muted ? Theme.danger : Theme.muted
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (root.audio)
                                        root.audio.muted = !root.audio.muted;
                                }
                            }
                        }
                    }

                    Text {
                        text: root.audio ? Math.round(root.audio.volume * 100) + "%" : "--"
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                        color: Theme.accent
                    }

                    Item { Layout.fillHeight: true }

                    Slider {
                        Layout.fillWidth: true
                        trackHeight: 6
                        thumbSize: 12
                        value: root.audio ? root.audio.volume : 0
                        activeColor: Theme.accent
                        onMoved: (v) => {
                            if (root.audio)
                                root.audio.volume = v;
                        }
                    }
                }
            }
        }

        // Theme
        CCard {
            Layout.fillWidth: true
            Layout.preferredHeight: 76

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: "Theme"
                        font.family: Theme.fontFamily
                        font.pixelSize: 8
                        color: Theme.fg
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: Theme.themeLabel
                        font.family: Theme.fontFamily
                        font.pixelSize: 8
                        color: Theme.accent
                    }
                }

                RowLayout {
                    spacing: 8

                    Repeater {
                        model: Theme.themeNames

                        delegate: Rectangle {
                            required property string modelData
                            width: 20
                            height: 20
                            radius: 10
                            color: Theme.accents[modelData] !== undefined ? Theme.accents[modelData] : Theme.muted
                            border.width: Theme.themeName === modelData ? 2 : 0
                            border.color: Theme.fg
                            Behavior on border.width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const p = mapToItem(null, width / 2, height / 2);
                                    root.themeRequested(modelData, p.x, p.y);
                                }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }
                }
            }
        }

        // Power row
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            spacing: 5

            Repeater {
                model: [
                    { label: "Lock", action: "lock" },
                    { label: "Logout", action: "exit" },
                    { label: "Sleep", action: "suspend" },
                    { label: "Reboot", action: "reboot" },
                    { label: "Off", action: "shutdown" },
                    { label: "Set", action: "settings" },
                ]

                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 10
                    color: area.containsMouse
                           ? (modelData.action === "shutdown" ? Theme.dangerSoft : Theme.pressed)
                           : Theme.hover
                    border.width: 1
                    border.color: Theme.border
                    Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }

                    Text {
                        anchors.centerIn: parent
                        text: modelData.label
                        font.family: Theme.fontFamily
                        font.pixelSize: 8
                        color: modelData.action === "shutdown" && area.containsMouse ? Theme.danger : Theme.fg
                    }

                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.runPower(modelData.action)
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
    }

    component CCard: Rectangle {
        radius: 14
        color: Theme.bgAlt
        border.width: 1
        border.color: Theme.border
    }

    component ToggleTile: Rectangle {
        id: tile
        property string label: ""
        property string sub: ""
        property bool active: false
        property bool available: true
        signal toggled()

        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 12
        color: tile.active ? Theme.accentSoft : Theme.hover
        border.width: 1
        border.color: tile.active ? Theme.accent : Theme.border
        opacity: tile.available ? 1.0 : 0.45
        Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 160 } }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 6

            Rectangle {
                width: 18
                height: 18
                radius: 9
                color: tile.active ? Theme.accent : Theme.hover

                Rectangle {
                    anchors.centerIn: parent
                    width: 6
                    height: 6
                    radius: 3
                    color: tile.active ? Theme.accentText : Theme.muted
                }
            }

            ColumnLayout {
                spacing: 0

                Text {
                    text: tile.label
                    font.family: Theme.fontFamily
                    font.pixelSize: 8
                    font.weight: Font.DemiBold
                    color: Theme.fg
                }

                Text {
                    text: tile.sub
                    font.family: Theme.fontFamily
                    font.pixelSize: 6
                    color: Theme.muted
                }
            }

            Item { Layout.fillWidth: true }
        }

        HoverHandler {
            id: tileHover
            cursorShape: Qt.PointingHandCursor
        }

        MouseArea {
            anchors.fill: parent
            enabled: tile.available
            onClicked: tile.toggled()
        }
    }
}
