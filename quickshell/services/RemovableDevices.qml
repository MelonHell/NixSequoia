pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Sequoia.Launcher

Singleton {
    id: devices

    property var drives: []
    property var operations: ({})
    property var feedback: []
    property int nextRequestId: 0
    property var openRequests: ({})

    function request(operation, drive, volume = null) {
        if (!bridge.running || operations[drive.id]) return
        const requestId = String(++nextRequestId)
        operations = Object.assign({}, operations, {
            [drive.id]: {operation, label: drive.label, driveId: drive.id, requestId}
        })
        bridge.write(JSON.stringify({operation, id: drive.id, volume: volume?.id}) + "\n")
    }

    function publish(operation, status, detail = "") {
        feedback = [...feedback, Object.assign({}, operation, {status, detail, feedbackId: operation.requestId})]
        feedbackTimer.restart()
    }

    function finish(operation, status, detail = "") {
        // IDs from the helper can be reused after it restarts.
        if (operations[operation.driveId]?.requestId === operation.requestId) {
            const remaining = Object.assign({}, operations)
            delete remaining[operation.driveId]
            operations = remaining
        }
        publish(operation, status, detail)
    }

    Timer {
        id: feedbackTimer
        interval: 8000
        onTriggered: devices.feedback = []
    }

    Connections {
        target: ApplicationLauncher

        function onOpenFinished(requestId, success, error) {
            const operation = devices.openRequests[requestId]
            if (!operation) return
            delete devices.openRequests[requestId]
            devices.finish(operation, success ? "opened" : "failed", error)
        }
    }

    ServiceProcess {
        id: bridge
        command: ["shell-removable-devices"]
        stdinEnabled: true
        onExited: {
            devices.drives = []
            for (const operation of Object.values(devices.operations)) {
                if (!devices.openRequests[operation.requestId])
                    devices.publish(operation, "changed")
            }
            devices.operations = {}
        }
        stdout: SplitParser {
            onRead: line => {
                let message
                try {
                    message = JSON.parse(line)
                    if (!message || typeof message !== "object")
                        throw new Error("expected an object")
                } catch (error) {
                    console.warn("Removable devices: invalid helper output", error)
                    return
                }
                if (Array.isArray(message.drives)) {
                    devices.drives = message.drives
                    return
                }
                const operation = devices.operations[message.id]
                if (!operation || message.operation !== operation.operation
                        || message.status === "working" || devices.openRequests[operation.requestId]) return
                if (message.status === "mounted" && operation.operation === "open" && message.uri) {
                    devices.openRequests[operation.requestId] = operation
                    ApplicationLauncher.open(message.uri, operation.requestId)
                } else {
                    devices.finish(operation, message.status === "mounted" ? "failed" : message.status, message.detail)
                }
            }
        }
    }
}
