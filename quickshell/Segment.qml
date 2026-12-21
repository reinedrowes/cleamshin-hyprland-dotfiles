import QtQuick
import QtQuick.Layouts

// A header group that becomes its own pill in "separated" island mode.
Rectangle {
    id: segment

    property bool separated: false
    default property alias content: row.data

    implicitWidth: row.implicitWidth + (separated ? 14 : 0)
    implicitHeight: 28
    radius: 10
    color: separated ? Theme.surface : "transparent"
    border.width: separated ? 1 : 0
    border.color: Theme.border

    Behavior on color { ColorAnimation { duration: 200; easing.type: Easing.OutCubic } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 2
    }
}
