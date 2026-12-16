pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "CaptureGraph.mjs" as CaptureGraph

Singleton {
    id: activity

    readonly property bool microphoneActive: activity.details.microphone.length > 0
    readonly property bool cameraActive: activity.details.camera.length > 0
    readonly property bool screenActive: activity.details.screen.length > 0
    readonly property bool active: microphoneActive || cameraActive || screenActive
    readonly property var details: captureDetails

    readonly property var graph: CaptureGraph.captureGraph(
        id => DesktopEntries.byId(id)?.name ?? "",
        executableName => {
            const matches = DesktopEntries.applications.values.filter(entry => {
                const executable = entry.command[0] || ""
                return executable.startsWith("/nix/store/") && executable.endsWith("/bin/" + executableName)
            })
            return matches.length === 1 ? matches[0].name : ""
        },
        Quickshell.processId)
    property var captureDetails: ({ microphone: [], camera: [], screen: [] })

    function refreshDetails() {
        const next = graph.details()
        if (JSON.stringify(next) !== JSON.stringify(captureDetails))
            captureDetails = next
    }

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { activity.refreshDetails() }
    }

    ServiceProcess {
        id: monitor
        command: ["pw-dump", "--monitor", "--no-colors"]
        confirmOutput: true

        stdout: SplitParser {
            // JSON strings escape newlines and nested arrays are indented.
            // Only a complete top-level monitor batch ends with this delimiter.
            splitMarker: "\n]\n"
            onRead: batch => {
                // pw-dump can emit single-line empty batches ("[]\n") without the "\n]\n" terminator.
                const cleaned = batch.replace(/^(?:\s*\[\s*\]\s*\n)+/, "")
                if (!cleaned.trim())
                    return
                try {
                    if (graph.update(JSON.parse(cleaned + "\n]"))) activity.refreshDetails()
                    monitor.markHealthy()
                } catch (error) {
                    console.warn("Capture activity: invalid PipeWire monitor batch", error)
                    monitor.running = false
                }
            }
        }

        onExited: activity.captureDetails = graph.reset()
    }
}
