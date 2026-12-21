import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Cleamshin quickshell bar: workspace buttons + power button.
// Themes (aurora/frost/blossom/dusk/ember) are read from current_theme.

ShellRoot {
    id: root

    property string themeName: "aurora"
    property var themes: ({
        aurora: {bg:"#1a1f2b", text:"#e6edf7", accent:"#7aa2f7", accent2:"#89dceb", wsActive:"#7aa2f7", wsActiveText:"#1a1f2b", wsInactive:"#3b3f4c", primCont:"#232833"},
        frost: {bg:"#e9eef5", text:"#1f2a3a", accent:"#2b7fff", accent2:"#4cc2ff", wsActive:"#2b7fff", wsActiveText:"#e9eef5", wsInactive:"#b8c7da", primCont:"#dce5f0"},
        blossom: {bg:"#f1e2ec", text:"#3a2a38", accent:"#f2a7c2", accent2:"#cba6f7", wsActive:"#f2a7c2", wsActiveText:"#f1e2ec", wsInactive:"#c9b3c8", primCont:"#e3d3e8"},
        dusk: {bg:"#16131f", text:"#e6e1f5", accent:"#b48ef7", accent2:"#7c6ff7", wsActive:"#b48ef7", wsActiveText:"#16131f", wsInactive:"#3a344a", primCont:"#1f1a2b"},
        ember: {bg:"#1f1a17", text:"#f6efe9", accent:"#f6a86e", accent2:"#f7c67a", wsActive:"#f6a86e", wsActiveText:"#1f1a17", wsInactive:"#4a3f39", primCont:"#2a2320"}
    })
    property string powermenuCmd: "/home/reined/cleamshin/rofi/powermenu.sh"

    // Load the active theme
    FileView {
        path: Qt.resolvedUrl("current_theme").toString()
        watchChanges: true
        onLoaded: root.themeName = (text() || "").trim()
    }

    // Top bar, one PanelWindow per screen
    Scope {
        id: barScope

        Variants {
            model: Quickshell.screens

            delegate: PanelWindow {
                id: barWindow
                required property var modelData
                screen: modelData

                anchors { top: true; left: true; right: true }
                implicitHeight: 36
                color: "transparent"
                exclusionMode: ExclusionMode.Normal
                exclusiveZone: 36

                Rectangle {
                    id: barContent
                    anchors.fill: parent
                    radius: 10
                    color: root.themes[root.themeName].bg

                    RowLayout {
                        anchors.fill: parent
                        spacing: 4

                        Item { width: 12 }

                        // Workspace buttons
                        Repeater {
                            model: Hyprland.workspaces
                            delegate: Rectangle {
                                id: wsDelegate
                                required property var modelData
                                readonly property var theme: root.themes[root.themeName]

                                implicitWidth: 36
                                height: 28
                                radius: 14
                                color: {
                                    if (modelData.focused) return theme.wsActive
                                    if (modelData.active) return theme.primCont
                                    return theme.wsInactive
                                }
                                opacity: modelData.focused ? 1.0 : (modelData.active ? 0.85 : 0.6)

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.id.toString()
                                    color: modelData.focused ? theme.wsActiveText : theme.text
                                    font.pixelSize: 13
                                    font.bold: modelData.focused
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Hyprland.dispatch("workspace " + modelData.id)
                                }
                            }
                        }

                        // Power button (opens the rofi power menu)
                        Rectangle {
                            width: 32
                            height: 28
                            radius: 14
                            color: root.themes[root.themeName].accent
                            Text {
                                anchors.centerIn: parent
                                text: "⏻"
                                color: root.themes[root.themeName].wsActiveText
                                font.pixelSize: 15
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Hyprland.dispatch("exec", root.powermenuCmd)
                            }
                        }

                        Item { width: 12 }
                    }
                }
            }
        }
    }
}
