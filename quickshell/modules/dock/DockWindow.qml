import QtQuick
import QtQuick.Dialogs as Dialogs
import Quickshell
import Quickshell.Wayland
import Sequoia.Launcher
import Sequoia.Material
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import qs.design
import qs.services
import qs.i18n
import qs.settings

ShellWindow {
    id: panel
    signal applicationsRequested()

    readonly property bool showRecent: ShellPreferences.showRecent && ShellPreferences.recentCount > 0 && RecentApps.entries.values.length > 0
    readonly property var layoutItems: {
        const items = Array.from(row.visibleChildren).filter(item => item instanceof DockTile || item instanceof ResizeHandle)
        // A task delegate can be inserted or moved after the folder delegates already exist.
        return items.sort((a, b) => a.Positioner.index - b.Positioner.index)
    }
    readonly property DockMetrics metrics: DockMetrics {
        preferredSize: ShellPreferences.iconSize
        screenWidth: panel.screen?.width ?? panel.width
        tileCount: panel.layoutItems.filter(item => item instanceof DockTile).length
        sectionCount: panel.layoutItems.filter(item => item instanceof ResizeHandle || item.separatorAfter).length
    }

    readonly property var restingLayout: {
        const centers = new Map()
        let width = 0
        for (const item of layoutItems) {
            if (item instanceof DockTile) {
                centers.set(item, width + metrics.pitch / 2)
                width += metrics.pitch + (item.separatorAfter ? metrics.sectionWidth : 0)
            } else {
                width += metrics.sectionWidth
            }
        }
        return { centers, width }
    }
    readonly property real restingLeft: (width - Math.min(restingLayout.width, width - 22)) / 2 - viewport.contentX
    readonly property real platePadding: 8 - 2 * metrics.blend
    readonly property real restingPlateWidth: Math.max(0, Math.min(metrics.screenWidth - 8, restingLayout.width + platePadding))
    readonly property real shelfDepth: metrics.shelfHeight + metrics.edgeMargin
    readonly property real rowLeft: viewport.x - viewport.contentX
    readonly property bool overflowing: viewport.contentWidth > viewport.width
    readonly property bool pointerHovered: hover.hovered || pointerPresence.hovered
    function tileInView(tile: Item): bool {
        return !hidden && visible && tile.visible
            && tile.x + tile.width > viewport.contentX && tile.x < viewport.contentX + viewport.width
    }
    readonly property DockTile tooltipTile: !hidden && openPopups === 0 && dragSourceIndex < 0
        ? layoutItems.find(item => item instanceof DockTile && item.tooltipAvailable) ?? null : null
    property real pointerX: 0
    // Popups anchor to a tile once, so the icons must not shrink while one is open.
    // Freeze magnification at resting scale during drag-and-drop so icons slide cleanly like macOS.
    property real magnificationStrength: (pointerHovered || openPopups > 0) && dragSourceIndex < 0 && ShellPreferences.magnify && !hidden ? 1 : 0
    Behavior on magnificationStrength { NumberAnimation { duration: Theme.motion.instant; easing.type: Easing.OutCubic } }

    function scaleFor(tile: Item): real {
        const center = restingLayout.centers.get(tile)
        if (center === undefined || magnificationStrength === 0) return 1
        // Clamp pointerX to the resting span so outer halves of expanded edge icons never shrink under the pointer.
        const clampedX = Math.max(restingLeft, Math.min(restingLeft + restingLayout.width, pointerX))
        const distance = Math.min(1, Math.abs(clampedX - restingLeft - center) / (metrics.magnificationRadius * metrics.pitch))
        return 1 + metrics.magnification * (1 + Math.cos(Math.PI * distance)) / 2 * magnificationStrength
    }

    property int openPopups: 0
    property int fileDragTiles: 0
    readonly property var workspacePopups: new Set()
    property var hoveredFocus: null

    function rememberPointerFocus(): void {
        const snapshot = PopupFocus.remember(null)
        if (snapshot) hoveredFocus = snapshot
    }

    onOpenPopupsChanged: {
        if (openPopups === 0 && hover.hovered)
            pointerX = hover.point.position.x
    }
    Component.onDestruction: PopupFocus.close(panel)

    function closeWorkspacePopups(): void {
        hoveredFocus = null
        for (const holder of Array.from(workspacePopups)) {
            const popup = holder.heldPopup
            if (popup?.dismiss) popup.dismiss()
            else popup?.close()
        }
        PopupFocus.close(panel)
    }

    property int dragSourceIndex: -1
    property int dragTargetIndex: -1
    property var dragIcon: ""
    property real dragPitch: 0
    property real dragLocalX: 0
    property real dragLocalY: 0
    property bool dragCanDetach: false
    readonly property bool dragDetaching: dragSourceIndex >= 0 && dragCanDetach
        && dragLocalY < plate.y - metrics.baseSize * 0.85

    function hasOpenPreview(exceptTile): bool {
        return layoutItems.some(item => item instanceof DockTile && item !== exceptTile && !!item.preview?.visible)
    }

    function closePreviews(exceptTile): void {
        for (const item of layoutItems) {
            if (item instanceof DockTile && item !== exceptTile && item.preview?.visible)
                item.preview.close()
        }
    }

    Connections {
        target: WindowCommands
        function onCurrentDesktopChanged() { panel.closeWorkspacePopups() }
        function onCurrentActivityChanged() { panel.closeWorkspacePopups() }
    }
    Connections {
        target: PopupFocus
        function onActiveWindowIdChanged() { if (panel.pointerHovered) panel.rememberPointerFocus() }
        function onActiveToplevelChanged() { if (panel.pointerHovered) panel.rememberPointerFocus() }
    }

    readonly property bool hidden: autoHide.hidden
    function hold(change, holder) {
        if (change > 0 && holder.heldPopup) workspacePopups.add(holder)
        if (change < 0) workspacePopups.delete(holder)
        if (holder.fileDrag) fileDragTiles = Math.max(0, fileDragTiles + change)
        else openPopups = Math.max(0, openPopups + change)
    }
    function configure() { settings.popup(plate, (plate.width - settings.implicitWidth) / 2, -settings.implicitHeight - 4) }
    function chooseFolder() { foldersDialog.open() }
    function canPinUrls(urls): bool {
        if (!urls || !urls.length) return false
        return urls.some(u => ApplicationLauncher.desktopIdForUrl(u) !== "" || ApplicationLauncher.isDirectory(u))
    }

    function taskTargetIndex(localX): int {
        if (taskItems.count <= 0) return -1
        for (let i = 0; i < taskItems.count; i++) {
            const target = taskItems.itemAt(i)
            if (!target) continue
            // Use resting row coordinates (ignoring Translate shift) so boundaries stay rock-solid while dragging.
            const left = panel.rowLeft + target.x
            if (i === 0 && localX < left) return 0
            if (localX >= left && localX < left + target.width) return i
            if (i === taskItems.count - 1 && localX >= left + target.width) return taskItems.count - 1
        }
        return -1
    }

    function startTaskDrag(from, iconSource, pitch, canDetach, sceneX, sceneY) {
        const local = panel.contentItem.mapFromGlobal(sceneX, sceneY)
        dragIcon = iconSource
        dragPitch = pitch
        dragCanDetach = canDetach
        dragLocalX = local.x
        dragLocalY = local.y
        dragSourceIndex = from
        dragTargetIndex = from
    }

    function updateTaskDrag(from, sceneX, sceneY) {
        const local = panel.contentItem.mapFromGlobal(sceneX, sceneY)
        dragLocalX = local.x
        dragLocalY = local.y
        dragSourceIndex = from
        dragTargetIndex = dragDetaching ? from : taskTargetIndex(local.x)
    }

    function cancelTaskDrag() {
        dragSourceIndex = -1
        dragTargetIndex = -1
        dragIcon = ""
        dragPitch = 0
        dragCanDetach = false
    }

    function finishTaskDrag(from, sceneX, sceneY) {
        const local = panel.contentItem.mapFromGlobal(sceneX, sceneY)
        dragLocalX = local.x
        dragLocalY = local.y
        const detaching = dragDetaching
        const targetIndex = detaching ? -1 : taskTargetIndex(local.x)
        cancelTaskDrag()
        if (detaching) {
            const idx = TaskService.tasks.makeModelIndex(from)
            const url = TaskService.tasks.data(idx, TaskManager.AbstractTasksModel.LauncherUrlWithoutIcon)
            if (url) TaskService.tasks.requestRemoveLauncher(url)
            return
        }
        if (targetIndex >= 0 && from !== targetIndex && TaskService.tasks.move(from, targetIndex))
            TaskService.tasks.syncLaunchers()
    }

    function moveTask(from, sceneX) {
        const localX = panel.contentItem.mapFromGlobal(sceneX, 0).x
        const targetIndex = taskTargetIndex(localX)
        if (targetIndex >= 0 && from !== targetIndex && TaskService.tasks.move(from, targetIndex))
            TaskService.tasks.syncLaunchers()
    }

    anchors { left: true; right: true; bottom: true }
    // Reserve space for the label above the largest zoomed and bouncing icon.
    implicitHeight: Math.max(Math.ceil(metrics.clampPreference(metrics.preferredSize) * 1.5) + 38,
        Math.ceil(metrics.baseSize * (1 + metrics.magnification) + metrics.artworkBottomInset + metrics.edgeMargin)
        + tooltip.height + tooltip.gap + 12)
    exclusiveZone: ShellPreferences.hideMode === ShellPreferences.AlwaysVisible ? Math.ceil(shelfDepth) : 0
    namespace: "sequoia-dock"
    // Keep keyboard focus off the dock surface so clicks never deactivate the focused application window.
    // Popups and context menus take keyboard input via their own native Wayland grab.
    keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: hitArea }
    BackgroundEffect.blurRegion: shelf.y < panel.height ? plate.blurRegion : null

    EdgeAutoHide {
        id: autoHide
        dodgeWindows: ShellPreferences.hideMode === ShellPreferences.DodgeWindows
        alwaysHide: ShellPreferences.hideMode === ShellPreferences.AutoHide
        // Wayland sends no pointer motion during a drag, so a dragged file reveals a hidden dock immediately.
        hovered: panel.pointerHovered
        immediateReveal: fileDrag.containsDrag
        held: panel.openPopups > 0 || panel.fileDragTiles > 0 || panel.dragSourceIndex >= 0
        revealDelay: Theme.delay.dockReveal
        fullscreenRevealDelay: Theme.delay.dockRevealFullscreen
        screenGeometry: panel.screen
            ? Qt.rect(panel.screen.x, panel.screen.y, panel.screen.width, panel.screen.height)
            : Qt.rect(0, 0, 0, 0)
        // Use the resting width so magnification cannot change what counts as overlap.
        screenRegion: {
            const screen = panel.screen
            if (!screen) return Qt.rect(0, 0, 0, 0)
            const inset = (screen.width - panel.restingPlateWidth) / 2
            const bottom = screen.y + screen.height
            return Qt.rect(screen.x + Math.floor(inset), bottom - Math.ceil(panel.shelfDepth),
                screen.width - 2 * Math.floor(inset), Math.ceil(panel.shelfDepth))
        }
    }
    Item {
        id: hitArea
        readonly property real activeHeight: panel.dragSourceIndex >= 0
            ? panel.height
            : Math.max(panel.shelfDepth,
                panel.pointerHovered || panel.openPopups > 0 ? row.height + panel.metrics.edgeMargin : panel.shelfDepth)
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        // Keep the reveal trigger narrow to the dock's own width so bottom corners never trigger or bounce the dock.
        width: panel.dragSourceIndex >= 0
            ? panel.width
            : Math.min(panel.width, Math.max(plate.width, panel.restingPlateWidth) + 24)
        height: panel.dragSourceIndex >= 0
            ? panel.height
            : Math.max(autoHide.revealThickness, Math.ceil(activeHeight - shelf.y))
        PointerPresence {
            id: pointerPresence
            anchors.fill: parent
        }
        DropArea {
            id: fileDrag
            property bool pinDropActive: false
            anchors.fill: parent
            // Reveal a hidden dock on any URL drag, and accept .desktop apps or directories to pin onto the dock.
            onEntered: event => {
                if (!event.hasUrls) {
                    pinDropActive = false
                    event.accepted = false
                    return
                }
                pinDropActive = panel.canPinUrls(event.urls)
                event.accepted = true
                event.action = pinDropActive ? Qt.CopyAction : Qt.IgnoreAction
            }
            onPositionChanged: event => {
                const pinnable = event.hasUrls && panel.canPinUrls(event.urls)
                pinDropActive = pinnable
                event.accepted = pinnable
                event.action = pinnable ? Qt.CopyAction : Qt.IgnoreAction
            }
            onExited: pinDropActive = false
            onDropped: event => {
                pinDropActive = false
                if (!event.hasUrls) {
                    event.accepted = false
                    return
                }
                let handled = false
                for (const u of event.urls) {
                    if (TaskService.pinUrl(u)) {
                        handled = true
                    } else if (ApplicationLauncher.isDirectory(u)) {
                        DockFolders.add(u)
                        handled = true
                    }
                }
                event.accepted = handled
                if (handled) event.acceptProposedAction()
            }
        }
    }
    HoverHandler {
        id: hover
        parent: panel.contentItem
        blocking: false
        onPointChanged: if (hovered && !panel.openPopups) panel.pointerX = point.position.x
        onHoveredChanged: {
            if (hovered) {
                panel.rememberPointerFocus()
                if (!panel.openPopups) panel.pointerX = point.position.x
            } else {
                panel.hoveredFocus = null
            }
        }
    }
    Item {
        id: shelf
        width: parent.width
        height: parent.height
        y: panel.hidden ? height : 0
        Behavior on y { NumberAnimation { duration: autoHide.transitionDuration; easing.type: Easing.OutCubic } }

        GlassSurface {
            id: plate
            windowOrigin: Qt.point(x, shelf.y + y)
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: panel.metrics.edgeMargin }
            width: Math.max(0, Math.min(panel.width - 8, row.width + panel.platePadding))
            height: panel.metrics.shelfHeight
            Rectangle {
                anchors.fill: parent
                radius: Theme.radius.popover
                color: "transparent"
                border.width: 2
                border.color: Theme.palette.control.accent
                visible: fileDrag.containsDrag && fileDrag.pinDropActive
            }
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: panel.configure()
            }
        }
        Flickable {
            id: viewport
            anchors { horizontalCenter: plate.horizontalCenter; bottom: plate.bottom }
            width: Math.max(0, Math.min(row.width, panel.width - 22))
            height: panel.implicitHeight - 8
            contentWidth: row.width
            contentHeight: height
            clip: true
            interactive: contentWidth > width
            boundsBehavior: Flickable.StopAtBounds
            Row {
                id: row
                anchors.bottom: parent.bottom
                height: panel.metrics.artworkBottomInset + Math.ceil(panel.metrics.baseSize * (1 + panel.metrics.magnification * panel.magnificationStrength))
                DockTile {
                    dock: panel; title: I18n.strings.applications
                    icon: "view-app-grid"; menu: settings
                    onActivated: panel.applicationsRequested()
                }
                Repeater {
                    id: taskItems
                    model: TaskService.tasks
                    TaskTile { dock: panel }
                }
                ResizeHandle { dock: panel; visible: panel.showRecent }
                Repeater {
                    model: panel.showRecent ? RecentApps.entries : null
                    RecentTile { dock: panel }
                }
                ResizeHandle { dock: panel }
                Repeater {
                    model: DockFolders.ordered
                    StackTile {
                        required property FolderContents modelData
                        dock: panel
                        folder: modelData
                    }
                }
            }
        }
    }
    // Floating icon following the cursor while reordering or dragging up to unpin (macOS style).
    Item {
        id: dragGhost
        visible: panel.dragSourceIndex >= 0
        z: 30
        property real size: Math.round(panel.metrics.baseSize * (panel.dragDetaching ? 0.92 : 1.08))
        x: Math.round(panel.dragLocalX - size / 2)
        y: Math.round(Math.max(4, Math.min(panel.height - size - 4, panel.dragLocalY - size / 2)))
        width: size
        height: size
        opacity: panel.dragDetaching ? 0.55 : 0.95
        Behavior on opacity { NumberAnimation { duration: Theme.motion.instant } }
        Behavior on size { NumberAnimation { duration: Theme.motion.instant; easing.type: Easing.OutCubic } }

        Kirigami.Icon {
            anchors.fill: parent
            source: panel.dragIcon
            roundToIconSize: false
            animated: false
        }
        Rectangle {
            visible: panel.dragDetaching
            anchors { right: parent.right; top: parent.top }
            width: 18
            height: 18
            radius: height / 2
            color: Theme.palette.system.red
            StatusSymbol {
                anchors.centerIn: parent
                symbol: "close"
                scale: 0.68
                color: Theme.palette.selection.foreground
            }
        }
    }
    Tooltip {
        id: tooltip
        readonly property int gap: 14
        wrapTitle: false
        maximumWidth: panel.width
        subject: panel.tooltipTile
        delay: Theme.delay.dockTooltip
        title: panel.tooltipTile?.title ?? ""
        readonly property point iconPosition: {
            const tile = panel.tooltipTile
            if (!tile) return Qt.point(0, 0)
            const anchor = tile.tooltipAnchor
            return Qt.point(panel.rowLeft + tile.x + anchor.x,
                shelf.y + viewport.y + row.y + tile.y + anchor.y)
        }
        anchorX: iconPosition.x
        y: Math.round(iconPosition.y - height - gap)
    }
    DockHold { dock: panel; active: foldersDialog.visible; heldPopup: foldersDialog }
    Dialogs.FolderDialog {
        id: foldersDialog
        title: I18n.strings.addFolderTitle
        acceptLabel: I18n.strings.selectFolder
        rejectLabel: I18n.strings.cancel
        onAccepted: DockFolders.add(selectedFolder)
    }
    DockSettingsMenu { id: settings; dock: panel }
}
