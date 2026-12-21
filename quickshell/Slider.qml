import QtQuick

// Fluent slider used by the island tabs.
Item {
    id: slider
    property real value: 0
    property color activeColor: Theme.accent
    property int trackHeight: 4
    property int thumbSize: 12
    signal moved(real v)

    implicitHeight: Math.max(18, thumbSize + 6)

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: slider.trackHeight
        radius: height / 2
        color: Theme.track
    }

    Rectangle {
        width: track.width * Math.max(0, Math.min(1, slider.value))
        height: slider.trackHeight
        radius: height / 2
        color: slider.activeColor
        anchors.verticalCenter: parent.verticalCenter
    }

    Rectangle {
        width: slider.thumbSize
        height: slider.thumbSize
        radius: slider.thumbSize / 2
        color: Theme.fg
        x: Math.max(0, Math.min(track.width - width, track.width * slider.value - width / 2))
        anchors.verticalCenter: parent.verticalCenter
    }

    MouseArea {
        anchors.fill: parent

        function give(x) {
            slider.moved(Math.max(0, Math.min(1, x / width)));
        }

        onPressed: (mouse) => give(mouse.x)
        onPositionChanged: (mouse) => {
            if (pressed)
                give(mouse.x);
        }
        onWheel: (wheel) => slider.moved(Math.max(0, Math.min(1, slider.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
