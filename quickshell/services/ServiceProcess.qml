import QtQuick
import Quickshell.Io

// Long-lived helpers should recover independently of the desktop session.
Process {
    id: helper
    running: true
    property int retryDelay: 2000
    property bool confirmOutput: false
    property bool healthy: false
    stderr: SplitParser { onRead: line => console.warn(helper.command[0] + ":", line) }
    onExited: (code, status) => console.warn(command[0], "exited with code", code, "status", status)

    function markHealthy(): void {
        if (!running || healthy) return
        healthy = true
        stable.restart()
    }

    // FailedToStart also changes running, but does not emit exited.
    onRunningChanged: {
        if (running) {
            retry.stop()
        } else {
            healthy = false
            stable.stop()
            retry.interval = retryDelay
            retryDelay = Math.min(retryDelay * 2, 60000)
            console.warn(command[0], "stopped, restarting in", retry.interval / 1000, "s")
            retry.restart()
        }
    }
    onStarted: if (!confirmOutput) markHealthy()
    readonly property Timer retry: Timer {
        onTriggered: helper.running = true
    }
    readonly property Timer stable: Timer {
        interval: 60000
        onTriggered: helper.retryDelay = 2000
    }
}
