import QtQuick

// Material Expressive 3 pill chip.
Rectangle {
    id: chip
    property string text: ""
    property bool selected: false
    signal clicked()

    width: 74
    height: 26
    radius: height / 2
    color: selected ? Theme.accent : (chipHover.hovered ? Theme.pressed : Theme.hover)
    scale: chipHover.hovered ? 1.05 : 1

    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }

    Text {
        anchors.centerIn: parent
        leftPadding: 10
        rightPadding: 10
        text: chip.text
        font.family: Theme.fontFamily
        font.pixelSize: 9
        font.weight: chip.selected ? Font.DemiBold : Font.Normal
        color: chip.selected ? Theme.accentText : Theme.muted
    }

    HoverHandler {
        id: chipHover
        cursorShape: Qt.PointingHandCursor
    }

    MouseArea {
        anchors.fill: parent
        onClicked: chip.clicked()
    }
}
