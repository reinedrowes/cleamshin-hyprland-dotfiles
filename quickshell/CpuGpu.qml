import QtQuick
import QtQuick.Layouts

// CPU & GPU tab: task-manager style overview.
Item {
    id: root
    property bool active: false

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        // CPU + GPU cards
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
            Layout.fillHeight: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 14
                color: Theme.bgAlt
                border.width: 1
                border.color: Theme.border

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: "CPU"
                            font.family: Theme.fontFamily
                            font.pixelSize: 8
                            font.letterSpacing: 1
                            color: Theme.muted
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: DeviceInfo.cores > 0 ? DeviceInfo.cores + " threads" : ""
                            font.family: Theme.fontFamily
                            font.pixelSize: 8
                            color: Theme.muted
                        }
                    }

                    Text {
                        text: DeviceInfo.cpu.length > 0 ? DeviceInfo.cpu : "Unknown CPU"
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        color: Theme.fg
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    RowLayout {
                        spacing: 10

                        Text {
                            text: SysInfo.ghz.toFixed(2) + " GHz"
                            font.family: Theme.fontFamily
                            font.pixelSize: 18
                            font.weight: Font.DemiBold
                            color: Theme.fg
                        }

                        Text {
                            text: Math.round(SysInfo.cpu) + "%"
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            color: Theme.accent
                        }
                    }

                    Sparkline {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        values: SysInfo.cpuHistory
                        color: Theme.accent
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 14
                color: Theme.bgAlt
                border.width: 1
                border.color: Theme.border

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: "GPU"
                            font.family: Theme.fontFamily
                            font.pixelSize: 8
                            font.letterSpacing: 1
                            color: Theme.muted
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: Math.round(SysInfo.temp) + "°C"
                            font.family: Theme.fontFamily
                            font.pixelSize: 8
                            color: SysInfo.temp > 80 ? Theme.danger : Theme.muted
                        }
                    }

                    Text {
                        text: DeviceInfo.gpu.length > 0 ? DeviceInfo.gpu : "Unknown GPU"
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        color: Theme.fg
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                    }

                    Item { Layout.fillHeight: true }

                    Text {
                        text: "UPTIME"
                        font.family: Theme.fontFamily
                        font.pixelSize: 7
                        font.letterSpacing: 1
                        color: Theme.muted
                    }

                    Text {
                        text: SysInfo.uptime
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: Theme.fg
                    }
                }
            }
        }

        // Kernel / temperature / processes summary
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

            InfoPill {
                Layout.fillWidth: true
                label: "KERNEL"
                value: SysInfo.kernel
            }

            InfoPill {
                Layout.fillWidth: true
                label: "TEMP"
                value: SysInfo.temp > 0 ? Math.round(SysInfo.temp) + "°C" : "--"
                accent: SysInfo.temp > 80 ? Theme.danger : Theme.fg
            }

            InfoPill {
                Layout.fillWidth: true
                label: "PROCESSES"
                value: SysInfo.processes.toString()
            }
        }

        // Top processes (task manager)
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
            implicitHeight: 64
            radius: 14
            color: Theme.bgAlt
            border.width: 1
            border.color: Theme.border

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 2

                Text {
                    text: "TOP PROCESSES"
                    font.family: Theme.fontFamily
                    font.pixelSize: 7
                    font.letterSpacing: 1
                    color: Theme.muted
                }

                Repeater {
                    model: SysInfo.topProcs

                    delegate: RowLayout {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        opacity: root.active ? 1 : 0
                        Behavior on opacity {
                            SequentialAnimation {
                                PauseAnimation { duration: root.active ? 160 + index * 40 : 0 }
                                NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
                            }
                        }
                        spacing: 6

                        Text {
                            text: modelData.name
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            color: Theme.fg
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: modelData.cpu + "%"
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            color: modelData.cpu > 30 ? Theme.accent : Theme.muted
                        }
                    }
                }
            }
        }
    }

    component InfoPill: Rectangle {
        id: pill
        property string label: ""
        property string value: ""
        property color accent: Theme.fg

        implicitHeight: 28
        radius: 9
        color: Theme.bgAlt
        border.width: 1
        border.color: Theme.border

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 9
            anchors.rightMargin: 9
            spacing: 6

            Text {
                text: pill.label
                font.family: Theme.fontFamily
                font.pixelSize: 7
                font.letterSpacing: 0.8
                color: Theme.muted
            }

            Item { Layout.fillWidth: true }

            Text {
                text: pill.value
                font.family: Theme.fontFamily
                font.pixelSize: 9
                font.weight: Font.DemiBold
                color: pill.accent
                elide: Text.ElideRight
            }
        }
    }
}
