import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

// Media tab: now playing + volume.
Item {
    id: root

    property bool active: false

    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    readonly property var audio: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null

    PwObjectTracker {
        objects: Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : []
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        // Now playing
        Rectangle {
        opacity: root.active ? 1 : 0
        Behavior on opacity {
            SequentialAnimation {
                PauseAnimation { duration: root.active ? 0 : 0 }
                NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
            }
        }
        transform: Translate {
            y: root.active ? 0 : 8
            Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
        }
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 14
            color: Theme.bgAlt
            border.width: 1
            border.color: Theme.border

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: "NOW PLAYING"
                        font.family: Theme.fontFamily
                        font.pixelSize: 8
                        font.letterSpacing: 1
                        color: Theme.muted
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: root.player ? (root.player.isPlaying ? "Playing" : "Paused") : ""
                        font.family: Theme.fontFamily
                        font.pixelSize: 8
                        color: Theme.accent
                    }
                }

                Text {
                    text: root.player ? (root.player.trackTitle || "Unknown title") : "Nothing playing"
                    font.family: Theme.fontFamily
                    font.pixelSize: 20
                    font.weight: Font.DemiBold
                    color: Theme.fg
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    text: root.player
                          ? ((root.player.trackArtist || "Unknown artist")
                             + (root.player.trackAlbum ? "  ·  " + root.player.trackAlbum : ""))
                          : "Start a media player to see it here"
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    color: Theme.muted
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    spacing: 6

                    MediaButton {
                        label: "Prev"
                        onClicked: if (root.player) root.player.previous()
                    }

                    MediaButton {
                        label: root.player && root.player.isPlaying ? "Pause" : "Play"
                        accent: true
                        onClicked: if (root.player) root.player.togglePlaying()
                    }

                    MediaButton {
                        label: "Next"
                        onClicked: if (root.player) root.player.next()
                    }

                    Item { Layout.fillWidth: true }
                }
            }
        }

        // Volume
        RowLayout {
        opacity: root.active ? 1 : 0
        Behavior on opacity {
            SequentialAnimation {
                PauseAnimation { duration: root.active ? 90 : 0 }
                NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
            }
        }
        transform: Translate {
            y: root.active ? 0 : 8
            Behavior on y { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
        }
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: "Volume"
                font.family: Theme.fontFamily
                font.pixelSize: 8
                color: Theme.muted
                width: 52
            }

            Slider {
                Layout.fillWidth: true
                value: root.audio ? root.audio.volume : 0
                activeColor: Theme.accent
                onMoved: (v) => {
                    if (root.audio)
                        root.audio.volume = v;
                }
            }

            Text {
                text: root.audio ? Math.round(root.audio.volume * 100) + "%" : "--"
                font.family: Theme.fontFamily
                font.pixelSize: 8
                color: Theme.fg
                width: 32
                horizontalAlignment: Text.AlignRight
            }

            Rectangle {
                width: 42
                height: 18
                radius: 7
                color: root.audio && root.audio.muted ? Theme.dangerSoft : Theme.hover

                Text {
                    anchors.centerIn: parent
                    text: "Mute"
                    font.family: Theme.fontFamily
                    font.pixelSize: 7
                    color: root.audio && root.audio.muted ? Theme.danger : Theme.muted
                }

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
    }

    component MediaButton: Rectangle {
        id: btn
        property string label: ""
        property bool accent: false
        signal clicked()

        width: 54
        height: 24
        radius: 8
        color: accent ? Theme.accentSoft : (hover.hovered ? Theme.pressed : Theme.hover)
        scale: hover.hovered ? 1.06 : 1

        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

        Text {
            anchors.centerIn: parent
            text: btn.label
            font.family: Theme.fontFamily
            font.pixelSize: 9
            font.weight: btn.accent ? Font.DemiBold : Font.Normal
            color: btn.accent ? Theme.accent : Theme.fg
        }

        HoverHandler {
            id: hover
            cursorShape: Qt.PointingHandCursor
        }

        MouseArea {
            anchors.fill: parent
            onClicked: btn.clicked()
        }
    }
}
