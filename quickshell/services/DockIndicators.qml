pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: service

    // Per desktop id: the badge, progress and urgency the helper reports.
    property var states: ({})

    ServiceProcess {
        command: ["dock-indicators"]
        onExited: service.states = ({})
        stdout: SplitParser {
            onRead: line => {
                try {
                    const snapshot = JSON.parse(line)
                    if (!snapshot || typeof snapshot !== "object" || Array.isArray(snapshot))
                        throw new Error("expected an object")
                    service.states = snapshot
                } catch (error) {
                    console.warn("Dock indicators: invalid helper output", error)
                }
            }
        }
    }
}
