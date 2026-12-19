import QtQuick
import Quickshell
import Sequoia.Launcher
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
    readonly property bool isActiveApp: {
        if (windows <= 0) return false
        if (model.IsActive) return true
        const activeIdx = tasks.activeTask
        if (!activeIdx.valid) return false
        return group ? (activeIdx.parent.valid && activeIdx.parent.row === index) : (activeIdx.row === index)
    }
    title: model.AppName || model.display || ""
    icon: model.decoration
    running: windows > 0
    active: isActiveApp
    windowCount: windows
    urgent: !!model.IsDemandingAttention || !!indicator.urgent
    launching: !!model.IsStartup
    separatorAfter: pinned && ShellPreferences.separators.includes(String(launcher))
    readonly property var indicator: DockIndicators.states[desktopId]
        ?? DockIndicators.states[String(model.AppId || "")]
        ?? DockIndicators.states[desktopId.toLowerCase()] ?? ({})
    badge: indicator["count-visible"] ? Number(indicator.count || 0) : 0
    progress: indicator["progress-visible"] ? Number(indicator.progress || 0) : -1
    reorderable: true
    dragHidden: dock.dragSourceIndex === index
    dragShift: {
        const from = dock.dragSourceIndex
        const to = dock.dragTargetIndex
        if (from < 0 || to < 0 || dock.dragDetaching || index === from) return 0
        if (from < to && index > from && index <= to) return -dock.dragPitch
        if (from > to && index >= to && index < from) return dock.dragPitch
        return 0
    }
    previewAvailable: running
    cyclesOnWheel: running
    lazyMenu: menuLoader
    lazyPreview: previewLoader
    menu: menuLoader.item
    preview: previewLoader.item

    function task(child = -1) {
        return child < 0 ? tasks.makeModelIndex(index) : tasks.makeModelIndex(index, child)
    }
    function cycle(direction, allowMinimize) {
        if (group && !windows) return
        const canMinimize = Boolean(allowMinimize)
        if (!group) {
            const target = task()
            const id = TaskService.windowId(target)
            const currentActive = TaskService.windowId(tasks.activeTask)
            const rememberedActive = dock.hoveredFocus?.windowId || PopupFocus.previousWindowId || ""
            const isActive = Boolean(id) && (currentActive === id || (!currentActive && rememberedActive === id))
            PopupFocus.forget()
            if (canMinimize && running && !model.IsMinimized && isActive) {
                dock.hoveredFocus = null
                tasks.requestToggleMinimized(target)
            } else {
                tasks.requestActivate(target)
            }
            return
        }
        PopupFocus.forget()
        const active = tasks.activeTask
        let currentChild = active.valid && active.parent.valid && active.parent.row === index ? active.row : -1
        if (currentChild < 0 && TaskService.lastActiveWindowId) {
            currentChild = TaskService.windowsAt(index).findIndex(win => win.uuid === TaskService.lastActiveWindowId)
        }
        const next = currentChild >= 0 ? (currentChild + direction + windows) % windows : 0
        tasks.requestActivate(task(next))
    }
    function publish() {
        if (!running || !dock.screen || !visible || dock.hidden) return
        const point = mapToItem(dock.contentItem, 0, 0)
        const rect = Qt.rect(point.x, point.y, interactiveWidth, height)
        for (let i = 0; i < windows; i++) {
            const idx = group ? task(i) : task()
            const winScreen = ScreenService.screenForWindow(idx)
            if (!winScreen || winScreen === dock.screen)
                tasks.requestPublishDelegateGeometry(idx, rect, tile)
        }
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
            if (preview?.visible) preview.close()
            if (model.CanLaunchNewInstance || model.IsLauncher) {
                launchAnimation()
                tasks.requestNewInstance(task())
            }
            return
        }
        if (!running) {
            if (preview?.visible) preview.close()
            launchAnimation()
            cycle(1, false)
            return
        }
        if (windows > 1) {
            if (preview?.visible) preview.close()
            else showWindows()
            return
        }
        if (preview?.visible) preview.close()
        cycle(1, true)
    }
    onScrolled: direction => cycle(direction, false)
    acceptsFileDrops: true
    onFilesDropped: urls => {
        const desktopIds = urls.map(u => ApplicationLauncher.desktopIdForUrl(u))
        if (desktopIds.length > 0 && desktopIds.every(Boolean)) {
            for (const u of urls) TaskService.pinUrl(u)
            return
        }
        tasks.requestOpenUrls(task(), urls)
    }
    onDragStarted: (localX, localY) => dock.startTaskDrag(index, icon, dock.metrics.pitch, pinned, localX, localY)
    onDragMoved: (localX, localY) => dock.updateTaskDrag(index, localX, localY)
    onDragCancelled: dock.cancelTaskDrag()
    onReordered: (localX, localY) => dock.finishTaskDrag(index, localX, localY)

    function showWindows() {
        dock.closePreviews(tile)
        const picker = ensurePreview()
        if (!picker) return
        picker.grabFocus = true
        picker.open()
    }

    Keys.onDownPressed: if (previewAvailable) showWindows()
    LazyLoader { id: menuLoader; TaskMenu { taskTile: tile } }
    LazyLoader { id: previewLoader; TaskPreview { taskTile: tile } }
}
