pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: state
    property var primary: null
    signal wallClockChanged()

    ServiceProcess {
        command: ["shell-system-state"]
        onExited: state.primary = null
        stdout: SplitParser {
            onRead: line => {
                let update
                try {
                    update = JSON.parse(line)
                } catch (error) {
                    console.warn("System state: invalid helper output", error)
                    return
                }
                if (update.primary !== undefined) state.primary = update.primary
                if (update.clock) state.wallClockChanged()
            }
        }
    }
}
