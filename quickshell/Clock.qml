import QtQuick

// Two-line clock for the island.
Item {
    id: root
    signal clicked()
    property date now: new Date()

    implicitWidth: col.width
    implicitHeight: col.height

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    Column {
        id: col
        anchors.centerIn: parent
        spacing: -2

        Text {
            text: Qt.formatDateTime(root.now, Theme.clockSeconds ? "HH:mm:ss" : "HH:mm")
            anchors.horizontalCenter: parent.horizontalCenter
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.weight: Font.DemiBold
            color: Theme.fg
        }

        Text {
            text: Qt.formatDateTime(root.now, "ddd, MMM d")
            anchors.horizontalCenter: parent.horizontalCenter
            font.family: Theme.fontFamily
            font.pixelSize: 8
            color: Theme.muted
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
