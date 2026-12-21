import QtQuick

// Padlock glyph for the lock button.
Item {
    id: root
    property color color: Theme.fg

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 1
        width: parent.width * 0.56
        height: parent.height * 0.5
        radius: width / 2
        color: "transparent"
        border.width: 1.6
        border.color: root.color
    }

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width * 0.78
        height: parent.height * 0.5
        radius: 2
        color: root.color
    }
}
