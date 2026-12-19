pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: service

    property bool nightLightAvailable: false
    property bool nightLightEnabled: false
    property bool nightLightRunning: false
    property int nightLightCurrentTemperature: 6500
    property int nightLightTargetTemperature: 4500
    property int nightLightConfiguredTemperature: 4500

    property bool powerProfilesAvailable: false
    property string powerProfile: ""
    property var powerProfiles: []

    property bool kbdBacklightAvailable: false
    property int kbdBacklightBrightness: 0
    property int kbdBacklightMax: 0

    signal osdRequested(string kind, int percent)

    ServiceProcess {
        id: helper
        command: ["shell-system-controls"]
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
                if (data.osd) {
                    service.osdRequested(String(data.osd.kind || ""), Number(data.osd.percent || 0))
                    return
                }
                if (data.nightLight) {
                    service.nightLightAvailable = !!data.nightLight.available
                    service.nightLightEnabled = !!data.nightLight.enabled
                    service.nightLightRunning = !!data.nightLight.running
                    service.nightLightCurrentTemperature = Number(data.nightLight.currentTemperature || 6500)
                    service.nightLightTargetTemperature = Number(data.nightLight.targetTemperature || 4500)
                    service.nightLightConfiguredTemperature = Number(data.nightLight.configuredTemperature || 4500)
                }
                if (data.powerProfiles) {
                    service.powerProfilesAvailable = !!data.powerProfiles.available
                    service.powerProfile = String(data.powerProfiles.active || "")
                    service.powerProfiles = Array.isArray(data.powerProfiles.profiles) ? data.powerProfiles.profiles : []
                }
                if (data.kbdBacklight) {
                    service.kbdBacklightAvailable = !!data.kbdBacklight.available
                    service.kbdBacklightBrightness = Number(data.kbdBacklight.brightness || 0)
                    service.kbdBacklightMax = Number(data.kbdBacklight.maxBrightness || 0)
                }
            }
        }
    }

    function send(payload): void {
        if (helper.running) helper.write(JSON.stringify(payload) + "\n")
    }

    function setNightLight(enabled: bool): void {
        nightLightEnabled = enabled
        send({ command: "setNightLight", enabled: enabled })
    }

    property int pendingNightTemp: -1
    Timer {
        id: nightTempTimer
        interval: 120
        onTriggered: {
            if (service.pendingNightTemp >= 1700) {
                service.send({ command: "setNightLightTemperature", temperature: service.pendingNightTemp })
                service.pendingNightTemp = -1
            }
        }
    }

    function setNightLightTemperature(temperature: int): void {
        const clamped = Math.max(1700, Math.min(6500, Math.round(temperature)))
        nightLightConfiguredTemperature = clamped
        pendingNightTemp = clamped
        nightTempTimer.restart()
    }

    function setPowerProfile(profile: string): void {
        if (!profile) return
        powerProfile = profile
        send({ command: "setPowerProfile", profile: profile })
    }

    function setKbdBacklight(brightness: int): void {
        const clamped = Math.max(0, Math.min(kbdBacklightMax, Math.round(brightness)))
        kbdBacklightBrightness = clamped
        send({ command: "setKbdBacklight", brightness: clamped })
    }
}
