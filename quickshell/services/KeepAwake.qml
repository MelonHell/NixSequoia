pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    readonly property bool active: state.acquired && lease.running
    readonly property bool pending: state.requested ? !active : lease.running
    readonly property bool failed: state.failed

    function toggle(reason: string): void {
        if (pending)
            return

        errorReset.stop()
        state.failed = false
        state.requested = !active
        if (state.requested) lease.command = ["shell-keep-awake", reason]
        lease.running = state.requested
    }

    QtObject {
        id: state

        property bool requested: false
        property bool acquired: false
        property bool failed: false
    }

    Timer {
        id: errorReset
        interval: 10000
        onTriggered: state.failed = false
    }

    Process {
        id: lease

        // FailedToStart emits runningChanged without emitting exited.
        onRunningChanged: {
            if (running)
                return

            state.acquired = false
            state.failed = state.requested
            state.requested = false
            if (state.failed) errorReset.restart()
        }

        stdout: SplitParser {
            onRead: line => {
                if (line === "active" && state.requested && lease.running)
                    state.acquired = true
            }
        }
        stderr: SplitParser {
            onRead: line => console.warn(line)
        }
    }
}
