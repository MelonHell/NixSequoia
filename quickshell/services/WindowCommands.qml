pragma Singleton
import QtQuick
import Quickshell
import Sequoia.Launcher
import org.kde.taskmanager as TaskManager

Singleton {
    id: service

    readonly property TaskManager.TasksModel tasks: TaskService.tasks

    readonly property alias currentDesktop: desktops.currentDesktop
    readonly property alias currentActivity: activities.currentActivity

    TaskManager.VirtualDesktopInfo { id: desktops }
    TaskManager.ActivityInfo { id: activities }

    function canHideWindow(index): bool {
        const roles = TaskManager.AbstractTasksModel
        return tasks.data(index, roles.IsMinimizable) && !tasks.data(index, roles.IsMinimized)
    }

    // Whether the window is on the current virtual desktop and activity.
    function isCurrent(index): bool {
        if (!index?.valid) return false
        const roles = TaskManager.AbstractTasksModel
        const screen = tasks.data(index, roles.ScreenGeometry)
        const desktop = (screen ? desktops.currentDesktopByScreenGeometry(screen) : null) ?? desktops.currentDesktop
        const windowDesktops = tasks.data(index, roles.VirtualDesktops) ?? []
        if (desktop && windowDesktops.length && !windowDesktops.includes(desktop)) return false

        const windowActivities = tasks.data(index, roles.Activities) ?? []
        return !(activities.currentActivity && windowActivities.length && !windowActivities.includes(activities.currentActivity))
    }

    function canRestoreFocus(index): bool {
        return isCurrent(index) && !tasks.data(index, TaskManager.AbstractTasksModel.IsMinimized)
    }

    function otherVisibleWindows(row: int): var {
        const roles = TaskManager.AbstractTasksModel
        const selected = tasks.makeModelIndex(row)
        if (!selected.valid) return []
        const appId = tasks.data(selected, roles.AppId)
        const launcher = String(tasks.data(selected, roles.LauncherUrlWithoutIcon) || "")
        const result = []
        for (let other = 0; other < tasks.count; ++other) {
            if (other === row) continue
            const task = tasks.makeModelIndex(other)
            if ((appId && tasks.data(task, roles.AppId) === appId)
                || (launcher && String(tasks.data(task, roles.LauncherUrlWithoutIcon)) === launcher)) continue

            for (const window of TaskService.windowsAt(other)) {
                const index = window.index
                const pid = Number(tasks.data(index, roles.AppPid))
                if (pid === Quickshell.processId || !canHideWindow(index) || !isCurrent(index)) continue
                result.push(window)
            }
        }
        return result
    }

    function windowCommands(row: int): var {
        const roles = TaskManager.AbstractTasksModel
        const windows = TaskService.windowsAt(row)
        return {
            hide: windows.some(window => canHideWindow(window.index)),
            hideOthers: otherVisibleWindows(row).length > 0,
            quit: windows.some(window => tasks.data(window.index, roles.IsClosable)),
            forceQuit: windows.some(window => windowProcessId(window.index) > 0)
        }
    }

    function windowProcessId(index): int {
        const pid = Number(tasks.data(index, TaskManager.AbstractTasksModel.AppPid))
        return Number.isInteger(pid) && pid > 1 && pid <= 2147483647 && pid !== Quickshell.processId ? pid : 0
    }

    function hideWindows(row: int, others: bool) {
        for (const window of others ? otherVisibleWindows(row) : TaskService.windowsAt(row)) {
            if (canHideWindow(window.index)) tasks.requestToggleMinimized(window.index)
        }
    }

    function quitWindows(row: int, force: bool) {
        const windows = TaskService.windowsAt(row)
        if (force) {
            ApplicationLauncher.forceQuitWindows(windows.map(window => ({uuid: window.uuid, pid: windowProcessId(window.index)})))
        } else {
            for (const window of windows) {
                if (tasks.data(window.index, TaskManager.AbstractTasksModel.IsClosable)) tasks.requestClose(window.index)
            }
        }
    }

    // Changes whenever the windows of an application can appear or go, so that bindings on senderWindow() re-evaluate.
    property int senderRevision: 0
    Connections {
        target: service.tasks
        function onRowsInserted() { service.senderRevision++ }
        function onRowsRemoved() { service.senderRevision++ }
        function onRowsMoved() { service.senderRevision++ }
        function onLayoutChanged() { service.senderRevision++ }
        function onModelReset() { service.senderRevision++ }
        function onDataChanged(first, last, changedRoles) {
            const roles = TaskManager.AbstractTasksModel
            if (!changedRoles.length || changedRoles.some(role => role === roles.AppId || role === roles.WinIdList
                    || role === roles.IsWindow || role === roles.IsGroupParent))
                service.senderRevision++
        }
    }

    // The window of an application used last (highest in the stacking order); launchers of pinned applications do not count.
    function senderWindow(desktopEntry: string): var {
        if (!desktopEntry) return null
        const roles = TaskManager.AbstractTasksModel
        const sender = TaskService.desktopId(desktopEntry)
        let target = null
        let topStacking = -Infinity
        for (let row = 0; row < tasks.count; row++) {
            const index = tasks.makeModelIndex(row)
            if (TaskService.desktopId(tasks.data(index, roles.AppId)) !== sender) continue
            for (const window of TaskService.windowsAt(row)) {
                const stacking = Number(tasks.data(window.index, roles.StackingOrder) ?? -1)
                if (target === null || stacking > topStacking) {
                    topStacking = stacking
                    target = window.index
                }
            }
        }
        return target
    }

    // Plasma's fallback for a notification without a default action: raise the application's window.
    function activateApplication(desktopEntry: string): bool {
        const index = senderWindow(desktopEntry)
        if (!index?.valid) return false
        PopupFocus.forget()
        tasks.requestActivate(index)
        return true
    }
}
