pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Live CPU / memory / temperature stats for the island.
Item {
    id: root

    property real cpu: 0
    property real ghz: 0
    property real ram: 0
    property real ramUsed: 0
    property real ramTotal: 0
    property real temp: 0
    property string uptime: ""
    property string kernel: ""
    property int processes: 0
    property var topProcs: []

    property var cpuHistory: []
    property var ramHistory: []
    readonly property int historyLength: 48

    function consume(text) {
        const out = {};
        for (const line of text.split("\n")) {
            const i = line.indexOf("=");
            if (i > 0)
                out[line.slice(0, i)] = line.slice(i + 1).trim();
        }

        if ("cpu" in out) {
            cpu = parseFloat(out.cpu) || 0;
            cpuHistory = cpuHistory.concat([cpu]).slice(-historyLength);
        }
        if ("ram" in out) {
            ram = parseFloat(out.ram) || 0;
            ramHistory = ramHistory.concat([ram]).slice(-historyLength);
        }
        if ("ghz" in out) ghz = parseFloat(out.ghz) || 0;
        if ("ramUsed" in out) ramUsed = parseFloat(out.ramUsed) || 0;
        if ("ramTotal" in out) ramTotal = parseFloat(out.ramTotal) || 0;
        if ("temp" in out) temp = parseFloat(out.temp) || 0;
        if ("uptime" in out) uptime = out.uptime;
        if ("kernel" in out) kernel = out.kernel;
        if ("processes" in out) processes = parseInt(out.processes) || 0;
        if ("topProcs" in out) {
            const list = [];
            for (const item of out.topProcs.split(",")) {
                const i = item.lastIndexOf(":");
                if (i > 0)
                    list.push({ name: item.slice(0, i), cpu: parseFloat(item.slice(i + 1)) });
            }
            topProcs = list;
        }
    }

    Process {
        id: sampler
        command: ["bash", Theme.cfgRoot + "/hypr/scripts/sysinfo.sh"]
        stdout: StdioCollector {
            id: collector
            onStreamFinished: root.consume(collector.text)
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: sampler.running = true
    }
}
