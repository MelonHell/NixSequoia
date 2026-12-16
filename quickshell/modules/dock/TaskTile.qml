import QtQuick
import Quickshell
import org.kde.taskmanager as TaskManager
import qs.design
import qs.services
import qs.settings

DockTile {
    id: tile
    required property int index
    required property var model
    readonly property TaskManager.TasksModel tasks: TaskService.tasks
    readonly property var launcher: model.LauncherUrlWithoutIcon
    readonly property bool pinned: model.IsLauncher || model.HasLauncher
    readonly property string desktopId: TaskService.desktopId(launcher)
    readonly property var desktop: {
        // The desktop entry cache loads after the task model on session startup.
        DesktopEntries.applications.values
        return DesktopEntries.byId(desktopId)
    }
    readonly property bool group: !!model.IsGroupParent
    readonly property int windows: group ? model.ChildCount : (model.IsWindow ? 1 : 0)
    title: model.AppName || model.display || ""
    icon: model.decoration
    running: windows > 0
    urgent: !!model.IsDemandingAttention
    launching: !!model.IsStartup
    separatorAfter: pinned && ShellPreferences.separators.includes(String(launcher))
    readonly property var indicator: DockIndicators.states[desktopId] ?? ({})
    badge: indicator["count-visible"] ? Number(indicator.count || 0) : 0
    progress: indicator["progress-visible"] ? Number(indicator.progress || 0) : -1
    reorderable: true
    previewAvailable: running
    cyclesOnWheel: running
    lazyMenu: menuLoader
    lazyPreview: previewLoader
    menu: menuLoader.item
    preview: previewLoader.item

    function task(child = -1) {
        return child < 0 ? tasks.makeModelIndex(index) : tasks.makeModelIndex(index, child)
    }
    function cycle(direction) {
        if (group && !windows) return
        PopupFocus.forget()
        if (!group) {
            tasks.requestActivate(task())
            return
        }
        const active = tasks.activeTask
        const next = active.valid && active.parent.valid && active.parent.row === index
            ? (active.row + direction + windows) % windows : 0
        tasks.requestActivate(task(next))
    }
    function publish() {
        if (!running || !dock.screen || !visible) return
        const point = mapToItem(dock.contentItem, 0, 0)
        const rect = Qt.rect(point.x, point.y, width, height)
        for (let i = 0; i < windows; i++)
            tasks.requestPublishDelegateGeometry(group ? task(i) : task(), rect, tile)
    }
    Timer { id: geometryTimer; interval: Theme.delay.publish; onTriggered: tile.publish() }
    Connections {
        target: tile.dock
        function onRowLeftChanged() { geometryTimer.restart() }
    }
    onXChanged: geometryTimer.restart()
    onWidthChanged: geometryTimer.restart()
    onWindowsChanged: geometryTimer.restart()
    onGroupChanged: geometryTimer.restart()
    Component.onCompleted: geometryTimer.restart()
    onActivated: (button, modifiers) => {
        if (button === Qt.MiddleButton || (modifiers & Qt.ShiftModifier)) {
            if (model.CanLaunchNewInstance || model.IsLauncher) {
                launchAnimation()
                tasks.requestNewInstance(task())
            }
        } else {
            if (!running) launchAnimation()
            cycle(1)
        }
    }
    onScrolled: direction => cycle(direction)
    acceptsFileDrops: true
    onFilesDropped: urls => tasks.requestOpenUrls(task(), urls)
    onReordered: sceneX => dock.moveTask(index, sceneX)

    function showWindows() {
        const picker = ensurePreview()
        if (!picker) return
        picker.grabFocus = true
        picker.open()
    }

    Keys.onDownPressed: if (previewAvailable) showWindows()
    LazyLoader { id: menuLoader; TaskMenu { taskTile: tile } }
    LazyLoader { id: previewLoader; TaskPreview { taskTile: tile } }
}
