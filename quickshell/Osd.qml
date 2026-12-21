import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// On-screen display for volume and brightness, shown just under the island.
PanelWindow {
    id: osd

    property var modelData
    screen: modelData

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: false
    color: "transparent"

    property string kind: "volume"
    property real level: 0
    property bool muted: false
    property bool shown: false
    property bool fading: false

    visible: Theme.osdEnabled && (shown || fading)

    // Pure display: never capture input.
    mask: Region {}

    Item {
        id: emptyItem
        width: 0
        height: 0
    }

    // Ignore the initial property notifications right after a (re)load.
    property bool armed: false

    Timer {
        interval: 900
        running: true
        onTriggered: osd.armed = true
    }

    function flash(kind, level, muted) {
        if (!osd.armed)
            return;
        osd.kind = kind;
        osd.level = Math.max(0, Math.min(1, level));
        osd.muted = muted;
        osd.shown = true;
        osd.fading = false;
        hideTimer.restart();
    }

    function hide() {
        osd.shown = false;
        osd.fading = true;
        fadeTimer.restart();
    }

    Timer {
        id: hideTimer
        interval: 1500
        onTriggered: osd.hide()
    }

    Timer {
        id: fadeTimer
        interval: 240
        onTriggered: osd.fading = false
    }

    // ---- volume ----
    readonly property var audio: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null

    PwObjectTracker {
        objects: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : []
    }

    Connections {
        target: osd.audio
        function onVolumeChanged() {
            osd.flash("volume", osd.audio.volume, osd.audio.muted);
        }
        function onMutedChanged() {
            osd.flash("volume", osd.audio.volume, osd.audio.muted);
        }
    }

    // ---- brightness ----
    property real brightness: -1

    Process {
        id: brightProc
        command: ["bash", "-c", "brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%'"]
        stdout: StdioCollector {
            id: brightOut
            onStreamFinished: {
                const v = parseInt(brightOut.text.trim());
                if (isNaN(v))
                    return;
                if (osd.brightness >= 0 && Math.abs(v - osd.brightness) >= 1)
                    osd.flash("brightness", v / 100, false);
                osd.brightness = v;
            }
        }
    }

    Timer {
        interval: 1200
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: brightProc.running = true
    }

    // ---- card ----
    Rectangle {
        id: osdCard

        anchors.top: parent.top
        anchors.topMargin: 64
        anchors.horizontalCenter: parent.horizontalCenter

        width: 264
        height: 60
        radius: 16
        color: Theme.surface
        border.width: 1
        border.color: Theme.border

        opacity: osd.shown ? 1 : 0
        scale: osd.shown ? 1 : 0.94

        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack } }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            Rectangle {
                width: 36
                height: 36
                radius: 10
                color: Theme.accentSoft

                OsdIcon {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    kind: osd.kind
                    muted: osd.muted
                    color: Theme.accent
                    scale: osd.shown ? 1 : 0.7
                    Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: osd.kind === "volume" ? (osd.muted ? "Muted" : "Volume") : "Brightness"
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        color: Theme.fg
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: Math.round(osd.level * 100) + "%"
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        color: Theme.muted
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 5
                    radius: 2.5
                    color: Theme.track

                    Rectangle {
                        width: parent.width * osd.level
                        height: parent.height
                        radius: 2.5
                        color: osd.kind === "volume" && osd.muted ? Theme.muted : Theme.accent
                        Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }
                }
            }
        }
    }
}
