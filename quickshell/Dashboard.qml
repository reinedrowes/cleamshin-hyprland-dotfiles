import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts

// Dashboard tab: an overview of everything.
Item {
    id: root
    property bool active: false

    property date now: new Date()
    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        // Hero clock
        RowLayout {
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

            ColumnLayout {
                spacing: -6

                Text {
                    text: Qt.formatDateTime(root.now, "HH:mm")
                    font.family: Theme.fontFamily
                    font.pixelSize: 38
                    font.weight: Font.DemiBold
                    color: Theme.fg
                }

                Text {
                    text: Qt.formatDateTime(root.now, "dddd, MMMM d")
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    color: Theme.muted
                }
            }

            Item { Layout.fillWidth: true }

            ColumnLayout {
                spacing: 0

                Text {
                    text: "Cleamshin"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: Theme.accent
                }

                Text {
                    text: Theme.themeLabel + " theme"
                    font.family: Theme.fontFamily
                    font.pixelSize: 8
                    color: Theme.muted
                }
            }
        }

        // Summary tiles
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

            SummaryTile {
                label: "CPU"
                value: Math.round(SysInfo.cpu) + "%"
                accent: Theme.accent
            }

            SummaryTile {
                label: "MEMORY"
                value: Math.round(SysInfo.ram) + "%"
                accent: Theme.accent2
            }

            SummaryTile {
                label: "PROCESSES"
                value: SysInfo.processes.toString()
                accent: Theme.muted
            }

            SummaryTile {
                label: "BATTERY"
                value: UPower.displayDevice.isLaptopBattery ? Math.round(UPower.displayDevice.percentage) + "%" : "--"
                accent: UPower.displayDevice.percentage < 20 ? Theme.danger : Theme.fg
            }
        }

        // Now playing + device
        Rectangle {
        opacity: root.active ? 1 : 0
        Behavior on opacity {
            SequentialAnimation {
                PauseAnimation { duration: root.active ? 180 : 0 }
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
                anchors.margins: 12
                spacing: 2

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
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: Theme.fg
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    text: root.player ? (root.player.trackArtist || "Unknown artist") : "Open a media player to see it here"
                    font.family: Theme.fontFamily
                    font.pixelSize: 9
                    color: Theme.muted
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Item { Layout.fillHeight: true }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Theme.border
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 4

                    Text {
                        text: "DEVICE"
                        font.family: Theme.fontFamily
                        font.pixelSize: 8
                        font.letterSpacing: 1
                        color: Theme.muted
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: DeviceInfo.product + (DeviceInfo.vendor.length > 0 ? "  ·  " + DeviceInfo.vendor : "")
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        color: Theme.fg
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    component SummaryTile: Rectangle {
        id: tile
        property string label: ""
        property string value: ""
        property color accent: Theme.fg

        Layout.fillWidth: true
        implicitHeight: 52
        radius: 12
        color: Theme.bgAlt
        border.width: 1
        border.color: Theme.border

        Column {
            anchors.centerIn: parent
            spacing: 1

            Text {
                text: tile.label
                anchors.horizontalCenter: parent.horizontalCenter
                font.family: Theme.fontFamily
                font.pixelSize: 7
                font.letterSpacing: 1
                color: Theme.muted
            }

            Text {
                text: tile.value
                anchors.horizontalCenter: parent.horizontalCenter
                font.family: Theme.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
                color: tile.accent
            }
        }
    }
}
