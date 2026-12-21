import Quickshell
import QtQuick
import QtQuick.Effects

// Draws the active theme's wallpaper in a background layer.
// Theme changes are revealed with a circular zoom-in: the new wallpaper
// is shown inside an expanding circle over the old one.
PanelWindow {
    id: root

    property var modelData
    screen: modelData

    // awww draws the wallpaper when it is the engine.
    visible: Theme.wallpaperEngine !== "awww"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    exclusionMode: ExclusionMode.Ignore
    aboveWindows: false
    focusable: false
    color: "black"

    // Click-through: the surface has an empty input region.
    mask: Region {}

    // Wallpaper currently shown as the base layer.
    property string shownWall: Theme.wallpaper

    // Ignore the initial theme load so the bar does not animate at startup.
    property bool ready: false
    property bool pendingReveal: false

    Timer {
        interval: 800
        running: true
        onTriggered: {
            root.ready = true;
            root.warmUp();
        }
    }

    function wallUrl(name) {
        return "file://" + Theme.cfgRoot + "/wallpapers/" + name;
    }

    function startReveal() {
        circle.width = 0;
        circle.height = 0;
        reveal.visible = true;
        revealAnim.restart();
    }

    // Compile the mask effect up front with a 2px circle, so the first real
    // theme switch does not hitch while shaders are built.
    function warmUp() {
        circle.width = 2;
        circle.height = 2;
        reveal.visible = true;
        warmTimer.restart();
    }

    Timer {
        id: warmTimer
        interval: 150
        onTriggered: {
            reveal.visible = false;
            circle.width = 0;
            circle.height = 0;
        }
    }

    Image {
        id: oldWall
        anchors.fill: parent
        source: root.wallUrl(root.shownWall)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        cache: true
    }

    // New wallpaper, rendered offscreen.
    Item {
        id: newWallSource
        anchors.fill: parent
        visible: false

        Image {
            id: newWall
            anchors.fill: parent
            source: oldWall.source
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            cache: true
        }
    }

    // Circle mask on an offscreen layer.
    Item {
        id: circleMask
        anchors.fill: parent
        layer.enabled: true
        visible: false

        Rectangle {
            id: circle
            anchors.centerIn: parent
            width: 0
            height: 0
            radius: width / 2
            color: "white"
        }
    }

    MultiEffect {
        id: reveal
        anchors.fill: parent
        source: newWallSource
        maskEnabled: true
        maskSource: circleMask
        visible: false
    }

    ParallelAnimation {
        id: revealAnim

        readonly property real maxSize: Math.sqrt(root.width * root.width + root.height * root.height) * 1.05

        NumberAnimation {
            target: circle
            property: "width"
            from: 0
            to: revealAnim.maxSize
            duration: 560
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: circle
            property: "height"
            from: 0
            to: revealAnim.maxSize
            duration: 560
            easing.type: Easing.OutCubic
        }

        onFinished: {
            root.shownWall = Theme.wallpaper;
            reveal.visible = false;
        }
    }

    Connections {
        target: newWall

        function onStatusChanged() {
            if (newWall.status === Image.Ready && root.pendingReveal) {
                root.pendingReveal = false;
                root.startReveal();
            }
        }
    }

    Connections {
        target: Theme

        function onWallpaperChanged() {
            if (!root.ready) {
                root.shownWall = Theme.wallpaper;
                return;
            }
            newWall.source = root.wallUrl(Theme.wallpaper);
            root.pendingReveal = true;
            if (newWall.status === Image.Ready) {
                root.pendingReveal = false;
                root.startReveal();
            }
        }
    }
}
