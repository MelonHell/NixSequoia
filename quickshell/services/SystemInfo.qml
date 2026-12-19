pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: info

    property bool loaded: false
    property string deviceName: ""
    property string chassis: "desktop"
    property string subtitle: ""
    property string cpu: ""
    property string gpu: ""
    property string memory: ""
    property string os: ""
    property string kernel: ""

    function refresh(): void {
        if (!probe.running) probe.running = true
    }

    Process {
        id: probe
        command: ["shell-system-info"]
        stdout: SplitParser {
            onRead: line => {
                let data
                try {
                    data = JSON.parse(line)
                } catch (e) {
                    return
                }
                info.deviceName = String(data.deviceName || "")
                info.chassis = String(data.chassis || "desktop")
                info.subtitle = String(data.subtitle || "")
                info.cpu = String(data.cpu || "")
                info.gpu = String(data.gpu || "")
                info.memory = String(data.memory || "")
                info.os = String(data.os || "")
                info.kernel = String(data.kernel || "")
                info.loaded = true
            }
        }
    }
}
