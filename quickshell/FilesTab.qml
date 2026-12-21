import Quickshell
import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel

// Files tab: a small file browser living inside the island.
Item {
    id: root

    property bool active: false
    property string currentPath: Quickshell.env("HOME")
    property var history: []

    function navigate(path) {
        if (path === root.currentPath)
            return;
        root.history.push(root.currentPath);
        root.currentPath = path;
    }

    function goBack() {
        if (root.history.length > 0)
            root.currentPath = root.history.pop();
    }

    function goUp() {
        const trimmed = root.currentPath.replace(/\/+$/, "");
        const cut = trimmed.lastIndexOf("/");
        root.navigate(cut <= 0 ? "/" : trimmed.substring(0, cut));
    }

    function pathOf(url) {
        return decodeURIComponent(url.toString().replace("file://", ""));
    }

    FolderListModel {
        id: folderModel
        folder: "file://" + root.currentPath
        showDirsFirst: true
        showHidden: false
        showDotAndDotDot: false
        sortField: FolderListModel.Name
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 6

        // Path bar
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 24
            spacing: 6

            Rectangle {
                Layout.fillWidth: true
                height: 24
                radius: 8
                color: Theme.bgAlt
                border.width: 1
                border.color: Theme.border

                Text {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    verticalAlignment: Text.AlignVCenter
                    text: root.currentPath
                    elide: Text.ElideMiddle
                    font.family: Theme.fontFamily
                    font.pixelSize: 9
                    color: Theme.muted
                }
            }

            Rectangle {
                width: 24
                height: 24
                radius: 8
                color: backHover.hovered ? Theme.pressed : Theme.hover
                Text { anchors.centerIn: parent; text: "←"; font.pixelSize: 10; color: Theme.fg }
                HoverHandler { id: backHover }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.goBack() }
            }

            Rectangle {
                width: 24
                height: 24
                radius: 8
                color: upHover.hovered ? Theme.pressed : Theme.hover
                Text { anchors.centerIn: parent; text: "↑"; font.pixelSize: 10; color: Theme.fg }
                HoverHandler { id: upHover }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.goUp() }
            }

            Rectangle {
                width: 24
                height: 24
                radius: 8
                color: homeHover.hovered ? Theme.pressed : Theme.hover
                Text { anchors.centerIn: parent; text: "⌂"; font.pixelSize: 11; color: Theme.fg }
                HoverHandler { id: homeHover }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.navigate(Quickshell.env("HOME")) }
            }
        }

        // Entries
        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            cellWidth: 92
            cellHeight: 78
            model: folderModel

            delegate: Item {
                id: cell
                required property string fileName
                required property string filePath
                required property bool fileIsDir

                width: grid.cellWidth
                height: grid.cellHeight

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 3
                    radius: 10
                    color: cellHover.hovered ? Theme.hover : "transparent"

                    Column {
                        anchors.centerIn: parent
                        spacing: 4

                        Item {
                            width: 34
                            height: 28
                            anchors.horizontalCenter: parent.horizontalCenter

                            // folder
                            Rectangle {
                                anchors.fill: parent
                                visible: cell.fileIsDir
                                radius: 5
                                color: Theme.accent

                                Rectangle {
                                    width: 14
                                    height: 4
                                    radius: 2
                                    y: -2
                                    x: 3
                                    color: Theme.accent
                                }
                            }

                            // file
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 3
                                visible: !cell.fileIsDir
                                radius: 3
                                color: "transparent"
                                border.width: 1.5
                                border.color: Theme.muted
                            }
                        }

                        Text {
                            width: 84
                            text: cell.fileName
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: 8
                            color: Theme.fg
                        }
                    }
                }

                HoverHandler {
                    id: cellHover
                    cursorShape: Qt.PointingHandCursor
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        const path = cell.filePath;
                        if (cell.fileIsDir)
                            root.navigate(path);
                        else
                            Quickshell.execDetached(["xdg-open", path]);
                    }
                }
            }
        }
    }
}
