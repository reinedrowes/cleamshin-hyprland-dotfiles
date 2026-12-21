pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Static hardware identity for the Devices tab.
Item {
    id: root

    property string vendor: ""
    property string product: ""
    property string version: ""
    property string board: ""
    property string boardVendor: ""
    property string biosVendor: ""
    property string biosVersion: ""
    property string biosDate: ""
    property string chassis: ""
    property string host: ""
    property string kernel: ""
    property string cpu: ""
    property int cores: 0
    property real memory: 0
    property string gpu: ""
    property string deviceImage: ""
    property string distro: ""
    property string distroId: ""
    property string distroLogo: ""

    function consume(text) {
        const out = {};
        for (const line of text.split("\n")) {
            const i = line.indexOf("=");
            if (i > 0)
                out[line.slice(0, i)] = line.slice(i + 1).trim();
        }
        vendor = out.vendor || "";
        product = out.product || "";
        version = out.version || "";
        board = out.board || "";
        boardVendor = out.boardVendor || "";
        biosVendor = out.biosVendor || "";
        biosVersion = out.biosVersion || "";
        biosDate = out.biosDate || "";
        chassis = out.chassis || "";
        host = out.host || "";
        kernel = out.kernel || "";
        cpu = out.cpu || "";
        cores = parseInt(out.cores) || 0;
        memory = parseFloat(out.memory) || 0;
        gpu = out.gpu || "";
        deviceImage = out.deviceImage || "";
        distro = out.distro || "";
        distroId = out.distroId || "";
        distroLogo = out.distroLogo || "";
    }

    Process {
        id: proc
        command: ["bash", Theme.cfgRoot + "/hypr/scripts/deviceinfo.sh"]
        stdout: StdioCollector {
            id: collector
            onStreamFinished: root.consume(collector.text)
        }
    }

    function reload() {
        proc.running = true;
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: proc.running = true
    }
}
