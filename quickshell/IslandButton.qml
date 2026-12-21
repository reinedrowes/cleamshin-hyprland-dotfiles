import QtQuick

// Small round-ish button with a Fluent hover state.
Rectangle {
    id: button
    property bool hovered: hover.hovered
    property bool active: false
    signal clicked()

    implicitWidth: 26
    implicitHeight: 26
    radius: 8
    color: hover.hovered || active ? Theme.hover : "transparent"

    scale: hover.hovered ? 1.06 : 1

    Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    MouseArea {
        anchors.fill: parent
        onClicked: button.clicked()
    }
}
