import QtQuick
import QtQuick.Layouts

// Compact live-stat chip for the island header.
Rectangle {
    id: chip
    property string label: ""
    property string value: ""
    property color dotColor: Theme.accent
    signal clicked()

    implicitWidth: row.implicitWidth + 14
    implicitHeight: 22
    radius: 8
    color: hover.hovered ? Theme.hover : "transparent"
    scale: hover.hovered ? 1.05 : 1

    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Rectangle {
            width: 5
            height: 5
            radius: 2.5
            color: chip.dotColor
        }

        Text {
            text: chip.label
            font.family: Theme.fontFamily
            font.pixelSize: 7
            color: Theme.muted
        }

        Text {
            text: chip.value
            font.family: Theme.fontFamily
            font.pixelSize: 9
            font.weight: Font.DemiBold
            color: Theme.fg
        }
    }

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    MouseArea {
        anchors.fill: parent
        onClicked: chip.clicked()
    }
}
