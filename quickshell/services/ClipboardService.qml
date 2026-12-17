pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: service

    property bool available: false
    property var items: []

    ServiceProcess {
        id: helper
        command: ["shell-clipboard"]
        stdinEnabled: true
        confirmOutput: true
        stdout: SplitParser {
            onRead: line => {
                let data
                try {
                    data = JSON.parse(line)
                } catch (e) {
                    return
                }
                helper.markHealthy()
                service.available = !!data.available
                service.items = Array.isArray(data.items) ? data.items : []
            }
        }
    }

    function send(payload): void {
        if (helper.running) helper.write(JSON.stringify(payload) + "\n")
    }

    function select(text: string): void {
        if (!text) return
        Quickshell.clipboardText = text
        send({ command: "select", text: text })
    }

    function clear(): void {
        items = []
        send({ command: "clear" })
    }

    function refresh(): void {
        send({ command: "refresh" })
    }
}
