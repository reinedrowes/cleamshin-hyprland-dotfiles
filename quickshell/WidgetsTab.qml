import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

// Widgets tab: calendar, weather and clipboard history.
Item {
    id: root

    property bool active: false

    // ---------------- calendar ----------------
    property date shownMonth: {
        const now = new Date();
        return new Date(now.getFullYear(), now.getMonth(), 1);
    }
    readonly property date today: new Date()
    readonly property var days: {
        const m = shownMonth;
        const first = new Date(m.getFullYear(), m.getMonth(), 1);
        const lead = first.getDay();
        const total = new Date(m.getFullYear(), m.getMonth() + 1, 0).getDate();
        const cells = [];
        for (let i = 0; i < lead; i++)
            cells.push(0);
        for (let d = 1; d <= total; d++)
            cells.push(d);
        return cells;
    }
    readonly property string monthLabel: Qt.formatDateTime(shownMonth, "MMMM yyyy")

    function shiftMonth(delta) {
        shownMonth = new Date(shownMonth.getFullYear(), shownMonth.getMonth() + delta, 1);
    }

    // ---------------- weather ----------------
    property string weather: ""
    property bool weatherFailed: false

    Process {
        id: weatherProc
        command: ["bash", "-c", "curl -s --max-time 8 'wttr.in/?format=%l|%C|%t' 2>/dev/null"]
        stdout: StdioCollector {
            id: weatherOut
            onStreamFinished: {
                const text = weatherOut.text.trim();
                root.weatherFailed = text.length === 0;
                root.weather = text;
            }
        }
    }

    readonly property var weatherParts: weather.length > 0 ? weather.split("|") : []

    Timer {
        interval: 1800000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: weatherProc.running = true
    }

    // ---------------- clipboard ----------------
    property var clipItems: []

    Process {
        id: clipList
        command: ["bash", "-c", "cliphist list 2>/dev/null | head -12"]
        stdout: StdioCollector {
            id: clipOut
            onStreamFinished: root.clipItems = clipOut.text.split("\\n").filter(l => l.trim().length > 0)
        }
    }

    Process {
        id: clipCopy
        property string itemId: ""
        command: ["bash", "-c", "cliphist decode " + itemId + " 2>/dev/null | wl-copy"]
    }

    Process {
        id: clipWipe
        command: ["cliphist", "wipe"]
        onExited: clipList.running = true
    }

    onActiveChanged: {
        if (active)
            clipList.running = true;
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 8

            // Calendar
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 14
                color: Theme.bgAlt
                border.width: 1
                border.color: Theme.border

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: root.monthLabel
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: Theme.fg
                        }

                        Item { Layout.fillWidth: true }

                        Rectangle {
                            width: 20
                            height: 20
                            radius: 6
                            color: prevHover.hovered ? Theme.pressed : Theme.hover
                            Text { anchors.centerIn: parent; text: "<"; font.pixelSize: 9; color: Theme.muted }
                            HoverHandler { id: prevHover }
                            MouseArea { anchors.fill: parent; onClicked: root.shiftMonth(-1) }
                        }

                        Rectangle {
                            width: 20
                            height: 20
                            radius: 6
                            color: nextHover.hovered ? Theme.pressed : Theme.hover
                            Text { anchors.centerIn: parent; text: ">"; font.pixelSize: 9; color: Theme.muted }
                            HoverHandler { id: nextHover }
                            MouseArea { anchors.fill: parent; onClicked: root.shiftMonth(1) }
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        columns: 7
                        columnSpacing: 2
                        rowSpacing: 2

                        Repeater {
                            model: ["S", "M", "T", "W", "T", "F", "S"]
                            delegate: Text {
                                required property string modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: 10
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData
                                font.family: Theme.fontFamily
                                font.pixelSize: 7
                                color: Theme.muted
                            }
                        }

                        Repeater {
                            model: root.days

                            delegate: Item {
                                required property int modelData
                                required property int index
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.preferredHeight: 14

                                readonly property bool isToday: modelData > 0
                                    && modelData === root.today.getDate()
                                    && root.shownMonth.getMonth() === root.today.getMonth()
                                    && root.shownMonth.getFullYear() === root.today.getFullYear()

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    radius: height / 2
                                    color: isToday ? Theme.accent : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData > 0 ? modelData : ""
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 8
                                        color: isToday ? Theme.accentText : Theme.fg
                                    }
                                }
                            }
                        }
                    }

                }
            }

            // Weather
            Rectangle {
                Layout.preferredWidth: 170
                Layout.fillHeight: true
                radius: 14
                color: Theme.bgAlt
                border.width: 1
                border.color: Theme.border

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 2

                    Text {
                        text: "WEATHER"
                        font.family: Theme.fontFamily
                        font.pixelSize: 8
                        font.letterSpacing: 1
                        color: Theme.muted
                    }

                    Item { Layout.fillHeight: true }

                    Text {
                        text: root.weatherFailed ? "--" : (root.weatherParts.length > 2 ? root.weatherParts[2] : "--")
                        font.family: Theme.fontFamily
                        font.pixelSize: 24
                        font.weight: Font.DemiBold
                        color: Theme.accent2
                    }

                    Text {
                        text: root.weatherFailed ? "offline" : (root.weatherParts.length > 1 ? root.weatherParts[1] : "")
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        color: Theme.fg
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Text {
                        text: root.weatherParts.length > 0 ? root.weatherParts[0] : ""
                        font.family: Theme.fontFamily
                        font.pixelSize: 8
                        color: Theme.muted
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Item { Layout.fillHeight: true }
                }
            }
        }

        // Clipboard
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 92
            radius: 14
            color: Theme.bgAlt
            border.width: 1
            border.color: Theme.border

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: "CLIPBOARD"
                        font.family: Theme.fontFamily
                        font.pixelSize: 8
                        font.letterSpacing: 1
                        color: Theme.muted
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: "clear"
                        font.family: Theme.fontFamily
                        font.pixelSize: 7
                        color: clearHover.hovered ? Theme.danger : Theme.muted
                        HoverHandler { id: clearHover }
                        MouseArea { anchors.fill: parent; onClicked: clipWipe.running = true }
                    }
                }

                Text {
                    visible: root.clipItems.length === 0
                    text: "Clipboard history is empty"
                    font.family: Theme.fontFamily
                    font.pixelSize: 8
                    color: Theme.muted
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Repeater {
                        model: root.clipItems.slice(0, 3)

                        delegate: Rectangle {
                            required property string modelData
                            Layout.fillWidth: true
                            height: 18
                            radius: 5
                            color: clipHover.hovered ? Theme.pressed : "transparent"

                            Text {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: 4
                                anchors.rightMargin: 4
                                text: modelData.replace(/\\s+/g, " ").substring(0, 90)
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: 8
                                color: Theme.fg
                            }

                            HoverHandler { id: clipHover }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const m = modelData.match(/^(\\d+)/);
                                    if (m) {
                                        clipCopy.itemId = m[1];
                                        clipCopy.running = true;
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
