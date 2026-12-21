import QtQuick
import Quickshell
import Qt.labs.folderlistmodel

// Fanned-panel wallpaper carousel (Tizen hero style).
Item {
    id: root

    property bool active: false
    property int cardWidth: 170

    signal applied(string path)

    focus: active

    onActiveChanged: {
        if (active)
            forceActiveFocus();
    }

    function applyCurrent() {
        const item = view.itemAtIndex(view.currentIndex);
        if (item) {
            Quickshell.execDetached([Theme.cfgRoot + "/hypr/scripts/set-wallpaper.sh", item.filePath]);
            root.applied(item.filePath);
        }
    }

    Keys.onLeftPressed: view.decrementCurrentIndex()
    Keys.onRightPressed: view.incrementCurrentIndex()
    Keys.onReturnPressed: applyCurrent()
    Keys.onEscapePressed: view.forceActiveFocus(Qt.BacktabFocusReason)

    WheelHandler {
        onWheel: (event) => {
            if (event.angleDelta.y > 0)
                view.decrementCurrentIndex();
            else
                view.incrementCurrentIndex();
        }
    }

    ListView {
        id: view
        anchors.fill: parent
        orientation: ListView.Horizontal
        spacing: -36
        clip: true
        snapMode: ListView.SnapOneItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: (width - root.cardWidth) / 2
        preferredHighlightEnd: (width + root.cardWidth) / 2
        highlightMoveDuration: 520
        flickDeceleration: 1200
        maximumFlickVelocity: 2400
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 2000

        model: FolderListModel {
            folder: "file://" + Theme.cfgRoot + "/wallpapers"
            nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
            showDirs: false
            sortField: FolderListModel.Name
        }

        delegate: Item {
            id: tile
            required property string fileName
            required property string filePath
            required property int index

            width: root.cardWidth
            height: view.height

            readonly property bool isCurrent: Theme.activeWallpaper.endsWith(fileName)
            readonly property real rel: {
                const step = width + view.spacing;
                const center = index * step + width / 2 - view.contentX;
                const half = view.width / 2;
                return Math.max(-1, Math.min(1, (center - half) / half));
            }

            z: 100 - Math.abs(index - view.currentIndex)

            Item {
                id: card
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.topMargin: 10 + Math.abs(tile.rel) * 8
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 30

                opacity: 1 - Math.abs(tile.rel) * 0.45
                scale: 1 - Math.abs(tile.rel) * 0.1

                transform: Matrix4x4 {
                    matrix: Qt.matrix4x4(
                        1, 0, 0, 0,
                        tile.rel * 0.18, 1, 0, 0,
                        0, 0, 1, 0,
                        0, 0, 0, 1)
                }

                Rectangle {
                    anchors.fill: parent
                    color: Theme.bgAlt
                    border.width: tile.isCurrent || ListView.isCurrentItem ? 2 : 1
                    border.color: tile.isCurrent
                                  ? Theme.accent
                                  : (ListView.isCurrentItem
                                     ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.5)
                                     : Theme.border)
                    clip: true
                    scale: cardHover.hovered ? 1.025 : 1
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on border.color { ColorAnimation { duration: 200 } }

                    Image {
                        anchors.fill: parent
                        source: "file://" + tile.filePath
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        smooth: true
                        cache: true
                    }
                }

                HoverHandler { id: cardHover }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        view.currentIndex = tile.index;
                        Quickshell.execDetached([Theme.cfgRoot + "/hypr/scripts/set-wallpaper.sh", tile.filePath]);
                    }
                }
            }

            Text {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 2
                anchors.horizontalCenter: parent.horizontalCenter
                width: root.cardWidth - 20
                horizontalAlignment: Text.AlignHCenter
                text: tile.fileName
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: 9
                color: tile.isCurrent ? Theme.accent : Theme.muted
            }
        }
    }
}
