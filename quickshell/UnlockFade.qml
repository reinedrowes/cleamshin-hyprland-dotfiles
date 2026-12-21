import Quickshell
import Quickshell.Io
import QtQuick

// Unlock transition: when hyprlock exits, dip to black (fade in) and
// then fade out into the Hyprland session.
PanelWindow {
    id: root

    property var modelData
    screen: modelData

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    exclusionMode: ExclusionMode.Ignore
    aboveWindows: true
    focusable: false
    color: "transparent"

    // Never capture input.
    mask: Region {}

    property bool wasLocked: false
    property bool armed: false

    Rectangle {
        id: shade
        anchors.fill: parent
        color: "black"
        opacity: 0
    }

    SequentialAnimation {
        id: dip

        NumberAnimation {
            target: shade
            property: "opacity"
            from: 0
            to: 1
            duration: 80
            easing.type: Easing.OutQuad
        }

        NumberAnimation {
            target: shade
            property: "opacity"
            from: 1
            to: 0
            duration: 240
            easing.type: Easing.OutCubic
        }
    }

    // One long-lived watcher: reacts within ~150ms of hyprlock exiting.
    Process {
        id: lockWatch
        running: true
        command: ["bash", "-c", "prev=''; while :; do locked=0; for c in /proc/[0-9]*/comm; do if [ \"$(cat \"$c\" 2>/dev/null)\" = \"hyprlock\" ]; then locked=1; break; fi; done; if [ \"$locked\" != \"$prev\" ]; then echo \"$locked\"; prev=\"$locked\"; fi; sleep 0.15; done"]
        stdout: SplitParser {
            onRead: line => {
                const locked = line.trim() === "1";
                if (!root.armed) {
                    root.wasLocked = locked;
                    root.armed = true;
                    return;
                }
                if (root.wasLocked && !locked)
                    dip.restart();
                root.wasLocked = locked;
            }
        }
    }
}
