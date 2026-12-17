pragma Singleton
import QtQuick
import Quickshell
import org.kde.taskmanager as TaskManager
import qs.settings

// Keep the last focused applications, including windows opened outside the dock.
// The desktop ID survives window destruction, logout and launcher reordering.
Singleton {
    id: service

    readonly property ScriptModel entries: ScriptModel {}

    function refresh() {
        if (!TaskService.ready) return
        const tasks = TaskService.tasks
        const roles = TaskManager.AbstractTasksModel
        const desktopId = idx => TaskService.desktopId(tasks.data(idx, roles.LauncherUrlWithoutIcon))
        const active = tasks.activeTask
        if (active.valid) {
            const id = desktopId(active)
            const entry = id ? DesktopEntries.byId(id) : null
            if (entry && !entry.noDisplay) ShellPreferences.remember(id)
        }
        const present = new Set()
        for (let i = 0; i < tasks.count; i++)
            present.add(desktopId(tasks.makeModelIndex(i)))
        entries.values = ShellPreferences.history.filter(id => !present.has(id))
            .map(id => DesktopEntries.byId(id)).filter(entry => entry && !entry.noDisplay)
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
