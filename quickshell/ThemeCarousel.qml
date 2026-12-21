import QtQuick
import Quickshell

// Fanned-panel theme carousel.
Item {
    id: root

    property bool active: false
    property int cardWidth: 160

    signal applied(string name)

    focus: active

    onActiveChanged: {
        if (active)
            forceActiveFocus();
    }

    function applyCurrent() {
        const item = view.itemAtIndex(view.currentIndex);
        if (item) {
            Quickshell.execDetached([Theme.cfgRoot + "/hypr/scripts/theme-set.sh", item.modelData]);
            root.applied(item.modelData);
        }
    }

    Keys.onLeftPressed: view.decrementCurrentIndex()
    Keys.onRightPressed: view.incrementCurrentIndex()
    Keys.onReturnPressed: applyCurrent()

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
        spacing: -30
        clip: true
        model: Theme.themeNames
        snapMode: ListView.SnapOneItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: (width - root.cardWidth) / 2
        preferredHighlightEnd: (width + root.cardWidth) / 2
        highlightMoveDuration: 520
        flickDeceleration: 1200
        maximumFlickVelocity: 2400
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 1600

        delegate: Item {
            id: tile
            required property string modelData
            required property int index

            width: root.cardWidth
            height: view.height

            z: 100 - Math.abs(index - view.currentIndex)

            readonly property real rel: {
                const step = width + view.spacing;
                const center = index * step + width / 2 - view.contentX;
                const half = view.width / 2;
                return Math.max(-1, Math.min(1, (center - half) / half));
            }

            Item {
                id: card
                anchors.fill: parent
                anchors.topMargin: 6 + Math.abs(tile.rel) * 6
                anchors.bottomMargin: 6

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
                    radius: 20
                    color: Theme.bgAlt
                    border.width: ListView.isCurrentItem || Theme.themeName === tile.modelData ? 2 : 1
                    border.color: Theme.accents[tile.modelData] !== undefined
                                  ? Theme.accents[tile.modelData]
                                  : Theme.border
                    scale: themeHover.hovered ? 1.025 : 1
                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on border.color { ColorAnimation { duration: 200 } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 6

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 30
                            height: 30
                            radius: 15
                            color: Theme.accents[tile.modelData] !== undefined ? Theme.accents[tile.modelData] : Theme.muted
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: tile.modelData.charAt(0).toUpperCase() + tile.modelData.slice(1)
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            color: Theme.fg
                        }
                    }
                }

                HoverHandler { id: themeHover }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        view.currentIndex = tile.index;
                        Quickshell.execDetached([Theme.cfgRoot + "/hypr/scripts/theme-set.sh", tile.modelData]);
                    }
                }
            }
        }
    }
}
