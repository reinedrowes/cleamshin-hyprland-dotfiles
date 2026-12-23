import QtQuick

// Two-line clock for the island.
Item {
    id: root
    signal clicked()
    property date now: new Date()
    property bool vertical: false

    implicitWidth: Math.max(col.width, vertCol.width)
    implicitHeight: Math.max(col.height, vertCol.height)

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    Column {
        id: col
        visible: !root.vertical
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

    Column {
        id: vertCol
        visible: root.vertical
        anchors.centerIn: parent
        spacing: -2

        Text {
            text: Qt.formatDateTime(root.now, "HH")
            anchors.horizontalCenter: parent.horizontalCenter
            font.family: Theme.fontFamily
            font.pixelSize: 11
            font.weight: Font.DemiBold
            color: Theme.fg
        }

        Text {
            text: Qt.formatDateTime(root.now, "mm")
            anchors.horizontalCenter: parent.horizontalCenter
            font.family: Theme.fontFamily
            font.pixelSize: 11
            color: Theme.muted
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
