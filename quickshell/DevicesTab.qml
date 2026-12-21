import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower

// Devices tab: hardware identity.
Item {
    id: root
    property bool active: false

    readonly property var rows: [
        { label: "MANUFACTURER", value: DeviceInfo.vendor },
        { label: "TYPE", value: DeviceInfo.chassis },
        { label: "MODEL", value: DeviceInfo.product + (DeviceInfo.version.length > 0 ? "  ·  " + DeviceInfo.version : "") },
        { label: "RELEASE DATE", value: "Feb 10, 2017" },
        { label: "FIRMWARE", value: (DeviceInfo.biosVendor + " " + DeviceInfo.biosVersion).trim() },
        { label: "BOARD", value: DeviceInfo.board },
        { label: "CPU", value: DeviceInfo.cpu },
        { label: "GPU", value: DeviceInfo.gpu },
        { label: "MEMORY", value: DeviceInfo.memory > 0 ? DeviceInfo.memory + " GB" : "" },
        { label: "KERNEL", value: DeviceInfo.kernel },
    ]

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        // Identity hero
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
            implicitHeight: 132
            radius: 14
            color: Theme.bgAlt
            border.width: 1
            border.color: Theme.border

            RowLayout {
                anchors.centerIn: parent
                spacing: 14

                Image {
                    Layout.preferredWidth: 120
                    Layout.preferredHeight: 96
                    Layout.maximumWidth: 120
                    Layout.maximumHeight: 96
                    Layout.alignment: Qt.AlignVCenter
                    sourceSize.width: 240
                    sourceSize.height: 192
                    source: DeviceInfo.deviceImage.length > 0 ? "file://" + DeviceInfo.deviceImage : ""
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                }

                Column {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 8

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: DeviceInfo.product.length > 0 ? DeviceInfo.product : "Unknown machine"
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                            color: Theme.fg
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 22
                            height: 22
                            radius: width / 2
                            color: "transparent"
                            border.width: 1
                            border.color: Theme.accent
                            visible: DeviceInfo.distroLogo.length > 0

                            Image {
                                anchors.centerIn: parent
                                width: 14
                                height: 14
                                sourceSize.width: 28
                                sourceSize.height: 28
                                source: DeviceInfo.distroLogo.length > 0 ? "file://" + DeviceInfo.distroLogo : ""
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: DeviceInfo.distro
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            color: Theme.accent
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: DeviceInfo.vendor + (DeviceInfo.host.length > 0 ? "  ·  " + DeviceInfo.host : "")
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        color: Theme.muted
                    }
                }
            }
        }

        // Spec grid
        GridLayout {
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
            Layout.fillHeight: true
            columns: 3
            rowSpacing: 6
            columnSpacing: 8

            Repeater {
                model: root.rows

                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    opacity: root.active ? 1 : 0
                    Behavior on opacity {
                        SequentialAnimation {
                            PauseAnimation { duration: root.active ? 120 + index * 35 : 0 }
                            NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                        }
                    }
                    implicitHeight: 26
                    radius: 9
                    color: Theme.bgAlt
                    border.width: 1
                    border.color: Theme.border

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 9
                        anchors.rightMargin: 9
                        spacing: 8

                        Text {
                            text: modelData.label
                            font.family: Theme.fontFamily
                            font.pixelSize: 7
                            font.letterSpacing: 0.8
                            color: Theme.muted
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            Layout.maximumWidth: parent.width * 0.62
                            text: modelData.value
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            color: Theme.fg
                            elide: Text.ElideRight
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                }
            }
        }
    }
}
