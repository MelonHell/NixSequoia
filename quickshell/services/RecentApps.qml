pragma Singleton
import QtQuick
import Quickshell
import org.kde.taskmanager as TaskManager
import qs.design
import qs.settings

// Keep the last focused applications, including windows opened outside the dock.
// Transient helpers (screenshot tools, system dialogs, KCM modules) are filtered out
// and windows must stay focused briefly before being recorded.
Singleton {
    id: service

    readonly property ScriptModel entries: ScriptModel {}
    property string pendingId: ""

    readonly property var excludedIds: new Set([
        "org.kde.spectacle",
        "spectacle",
        "flameshot",
        "org.flameshot.flameshot",
        "ksnip",
        "org.ksnip.ksnip",
        "com.dec05eba.gpu_screen_recorder",
        "gpu-screen-recorder",
        "kdialog",
        "org.kde.kdialog",
        "org.kde.drkonqi",
        "org.kde.kinfocenter",
        "org.kde.kmenuedit",
        "org.kde.kwalletmanager",
        "org.kde.kwalletmanager5",
        "org.kde.polkit-kde-authentication-agent-1",
        "org.kde.xwaylandvideobridge",
        "org.kde.ksecretd",
        "org.kde.plasma.emojier",
        "org.kde.kfind",
        "org.kde.kcolorchooser",
        "org.kde.keditbookmarks"
    ])

    function eligible(id: string): bool {
        if (!id) return false
        const lower = id.toLowerCase()
        if (excludedIds.has(lower)) return false
        if (lower.startsWith("kcm_") || lower.startsWith("org.kde.kcm_")) return false
        if (lower.includes("polkit") || lower.includes("screenshot") || lower.includes("spectacle")) return false
        const entry = DesktopEntries.byId(id)
        if (!entry || entry.noDisplay) return false
        return true
    }

    Timer {
        id: dwellTimer
        interval: Theme.delay.recentDwell
        onTriggered: {
            if (!service.pendingId || !TaskService.ready) return
            const tasks = TaskService.tasks
            const roles = TaskManager.AbstractTasksModel
            const active = tasks.activeTask
            if (!active.valid) return
            const currentId = TaskService.desktopId(tasks.data(active, roles.LauncherUrlWithoutIcon))
            if (currentId === service.pendingId && service.eligible(currentId))
                ShellPreferences.remember(currentId)
        }
    }

    function refresh() {
        if (!TaskService.ready) return
        const tasks = TaskService.tasks
        const roles = TaskManager.AbstractTasksModel
        const desktopId = idx => TaskService.desktopId(tasks.data(idx, roles.LauncherUrlWithoutIcon))
        const active = tasks.activeTask
        if (active.valid) {
            const id = desktopId(active)
            if (eligible(id)) {
                if (id !== pendingId) {
                    pendingId = id
                    dwellTimer.restart()
                }
            } else {
                pendingId = ""
                dwellTimer.stop()
            }
        } else {
            pendingId = ""
            dwellTimer.stop()
        }
        const present = new Set()
        for (let i = 0; i < tasks.count; i++)
            present.add(desktopId(tasks.makeModelIndex(i)))
        entries.values = ShellPreferences.history
            .filter(id => !present.has(id) && eligible(id))
            .map(id => DesktopEntries.byId(id))
            .filter(entry => entry && !entry.noDisplay)
            .slice(0, ShellPreferences.recentCount)
    }

    Component.onCompleted: Qt.callLater(refresh)

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { Qt.callLater(service.refresh) }
    }
    Connections {
        target: ShellPreferences
        function onHistoryChanged() { Qt.callLater(service.refresh) }
        function onRecentCountChanged() { Qt.callLater(service.refresh) }
    }
    Connections {
        target: TaskService
        function onReadyChanged() { Qt.callLater(service.refresh) }
    }
    Connections {
        target: TaskService.tasks
        function onLauncherListChanged() { Qt.callLater(service.refresh) }
        function onActiveTaskChanged() { Qt.callLater(service.refresh) }
        function onCountChanged() { Qt.callLater(service.refresh) }
        function onModelReset() { Qt.callLater(service.refresh) }
        function onDataChanged(topLeft, bottomRight, roles) {
            // Window titles change constantly; only the launcher id affects the recent list.
            if (!roles.length || roles.includes(TaskManager.AbstractTasksModel.LauncherUrlWithoutIcon))
                Qt.callLater(service.refresh)
        }
    }
}
