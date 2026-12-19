pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.design

// Native Polkit Authentication Agent service backed by helpers/polkit-agent.py.
Singleton {
    id: service

    property bool active: false
    property string cookie: ""
    property string actionId: ""
    property string message: ""
    property string iconName: ""
    property var identities: []
    property int selectedIdentityIndex: 0
    property bool busy: false
    property string errorMessage: ""

    signal rejected()

    readonly property var selectedIdentity: identities.length > 0
        ? identities[Math.max(0, Math.min(selectedIdentityIndex, identities.length - 1))]
        : ({ name: Quickshell.env("USER") || "", fullName: Quickshell.env("USER") || "", uid: 1000 })

    function clearState(): void {
        active = false
        cookie = ""
        actionId = ""
        message = ""
        iconName = ""
        identities = []
        selectedIdentityIndex = 0
        busy = false
        errorMessage = ""
    }

    function submit(password: string): void {
        if (!active || busy || !cookie) return
        busy = true
        errorMessage = ""
        agentProc.write(JSON.stringify({
            command: "respond",
            cookie: cookie,
            identity: selectedIdentity.name,
            response: password
        }) + "\n")
    }

    function cancel(): void {
        if (!active || !cookie) return
        const currentCookie = cookie
        clearState()
        agentProc.write(JSON.stringify({
            command: "cancel",
            cookie: currentCookie
        }) + "\n")
    }

    Process {
        id: agentProc
        command: ["shell-polkit-agent"]
        running: true
        stdinEnabled: true

        stdout: SplitParser {
            onRead: line => {
                if (!line || !line.trim()) return
                try {
                    const msg = JSON.parse(line)
                    if (msg.type === "request") {
                        service.cookie = String(msg.cookie || "")
                        service.actionId = String(msg.actionId || "")
                        service.message = String(msg.message || "")
                        service.iconName = String(msg.iconName || "")
                        service.identities = Array.isArray(msg.identities) ? msg.identities : []
                        service.selectedIdentityIndex = 0
                        service.busy = false
                        service.errorMessage = ""
                        service.active = true
                    } else if (msg.type === "error") {
                        if (String(msg.cookie || "") === service.cookie) {
                            service.busy = false
                            service.errorMessage = String(msg.message || "")
                            service.rejected()
                        }
                    } else if (msg.type === "done") {
                        if (String(msg.cookie || "") === service.cookie)
                            service.clearState()
                    }
                } catch (e) {
                    console.warn("PolkitService: invalid helper JSON:", e)
                }
            }
        }

        onExited: {
            service.clearState()
            restartTimer.restart()
        }
    }

    Timer {
        id: restartTimer
        interval: Theme.delay.confirm
        onTriggered: agentProc.running = true
    }
}
