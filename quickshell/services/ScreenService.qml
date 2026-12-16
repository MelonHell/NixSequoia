pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Wayland
import org.kde.taskmanager as TaskManager

Singleton {
    id: service

    readonly property var connectedScreens: Quickshell.screens.filter(screen => screen.name && screen.width > 0 && screen.height > 0)
    property rect activeTaskScreenGeometry
    readonly property ShellScreen activeScreen: {
        return screenForGeometry(activeTaskScreenGeometry)
            ?? ToplevelManager.activeToplevel?.screens.find(screen => connectedScreens.includes(screen)) ?? null
    }

    function screenForGeometry(geometry): ShellScreen {
        return geometry ? connectedScreens.find(screen => screen.x === geometry.x && screen.y === geometry.y
            && screen.width === geometry.width && screen.height === geometry.height) ?? null : null
    }

    function screenForWindow(index): ShellScreen {
        return index?.valid ? screenForGeometry(TaskService.tasks.data(index, TaskManager.AbstractTasksModel.ScreenGeometry)) : null
    }

    function updateActiveTaskScreenGeometry() {
        const tasks = TaskService.tasks
        const active = tasks.activeTask
        const geometry = active.valid ? tasks.data(active, TaskManager.AbstractTasksModel.ScreenGeometry) : null
        activeTaskScreenGeometry = geometry ?? Qt.rect(0, 0, 0, 0)
    }

    Component.onCompleted: Qt.callLater(updateActiveTaskScreenGeometry)

    Connections {
        target: TaskService.tasks
        function onActiveTaskChanged() { Qt.callLater(service.updateActiveTaskScreenGeometry) }
        function onDataChanged(topLeft, bottomRight, roles) {
            if (!roles.length || roles.includes(TaskManager.AbstractTasksModel.ScreenGeometry))
                Qt.callLater(service.updateActiveTaskScreenGeometry)
        }
        function onModelReset() { Qt.callLater(service.updateActiveTaskScreenGeometry) }
    }
}
