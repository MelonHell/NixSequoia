pragma Singleton
import QtQuick
import Quickshell
import Sequoia.Launcher
import org.kde.taskmanager as TaskManager
import qs.settings

// The task model, pinned launchers and their order. Screens, recent apps, window commands,
// thumbnails and indicators are separate services that read this model.
Singleton {
    id: service
    readonly property alias tasks: applications
    readonly property alias minimizedTasks: minimized
    readonly property bool ready: applications.initialized
    property string lastActiveWindowId: ""

    function desktopId(launcher): string {
        return String(launcher || "").split("/").pop().replace(/^applications:/, "").replace(/\.desktop$/, "")
    }

    function launcherFor(id: string): string {
        return applications.launcherList.find(url => desktopId(url) === id) || ""
    }

    function pin(id: string) {
        if (!id) return
        applications.requestAddLauncher("applications:" + id + ".desktop")
    }

    function pinUrl(url): bool {
        const id = ApplicationLauncher.desktopIdForUrl(url)
        if (!id) return false
        if (!launcherFor(id)) pin(id)
        return true
    }

    function windowId(index): string {
        const roles = TaskManager.AbstractTasksModel
        if (!index?.valid || !applications.data(index, roles.IsWindow)) return ""
        return String(applications.data(index, roles.WinIdList)?.[0] || "")
    }

    function windowIndex(id: string): var {
        for (let row = 0; row < applications.count; ++row) {
            const match = windowsAt(row).find(window => window.uuid === id)
            if (match) return match.index
        }
        return applications.makeModelIndex(-1)
    }

    function windowsAt(row: int): var {
        const parent = applications.makeModelIndex(row)
        if (!parent.valid) return []

        const roles = TaskManager.AbstractTasksModel
        const group = applications.data(parent, roles.IsGroupParent)
        const count = group ? applications.rowCount(parent) : 1
        const windows = []
        for (let child = 0; child < count; child++) {
            const index = group ? applications.makeModelIndex(row, child) : parent
            const uuid = windowId(index)
            if (!uuid) continue

            const app = applications.data(index, roles.AppName) || applications.data(parent, roles.AppName) || ""
            const title = applications.data(index, Qt.DisplayRole) || app
            windows.push({ index, uuid, title, app })
        }
        return windows
    }

    TaskManager.TasksModel {
        id: applications
        property bool initialized: false
        filterByScreen: false
        groupMode: TaskManager.TasksModel.GroupApplications
        groupingWindowTasksThreshold: -1
        sortMode: TaskManager.TasksModel.SortManual
        separateLaunchers: false
        launchInPlace: true
        hideActivatedLaunchers: true

        Component.onCompleted: {
            launcherList = ShellPreferences.launchers
            initialized = true
        }
        onLauncherListChanged: {
            if (!initialized) return
            ShellPreferences.setLaunchers(launcherList)
        }
        onActiveTaskChanged: {
            const id = service.windowId(activeTask)
            if (id) service.lastActiveWindowId = id
        }
    }

    TaskManager.TasksModel {
        id: minimized
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterNotMinimized: true
    }
}
