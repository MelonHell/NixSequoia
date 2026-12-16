pragma Singleton
import QtQuick
import Quickshell
import org.kde.taskmanager as TaskManager

// One ScreencastingRequest per window, shared by everything that shows its thumbnail.
Singleton {
    id: service

    readonly property var requests: new Map()

    Component { id: requestComponent; TaskManager.ScreencastingRequest {} }

    function acquire(uuid: string): var {
        let entry = requests.get(uuid)
        if (!entry) {
            entry = { request: requestComponent.createObject(service, {uuid}), count: 0 }
            requests.set(uuid, entry)
        }
        entry.count++
        return entry.request
    }

    function release(uuid: string): void {
        const entry = requests.get(uuid)
        if (entry && --entry.count === 0) {
            requests.delete(uuid)
            entry.request?.destroy()
        }
    }
}
