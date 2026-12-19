import QtQuick
import Quickshell
import org.kde.taskmanager as TaskManager
import qs.design

Scope {
    id: edge
    required property rect screenRegion
    property rect screenGeometry: Qt.rect(0, 0, 0, 0)
    property bool dodgeWindows: false
    property bool alwaysHide: false
    property bool hovered: false
    property bool held: false
    property bool immediateReveal: false
    property int revealDelay: 0
    property int fullscreenRevealDelay: 0
    property bool hidden: false
    readonly property int revealThickness: 2
    readonly property int transitionDuration: Theme.motion.standard
    readonly property bool hasFullscreen: overlap.item?.hasFullscreen === true
    readonly property bool shouldHideWhenIdle: alwaysHide || overlap.item?.hasWindow === true
    property rect filterRegion: Qt.rect(0, 0, 0, 0)

    function publishFilterRegion() {
        filterRegion = screenRegion
    }

    function syncVisibility() {
        if (!shouldHideWhenIdle || held || immediateReveal) {
            hideDelay.stop()
            showDelay.stop()
            hidden = false
            return
        }
        if (hovered) {
            hideDelay.stop()
            if (!hidden) return
            const wait = hasFullscreen && fullscreenRevealDelay > 0 ? fullscreenRevealDelay : revealDelay
            if (wait <= 0) {
                showDelay.stop()
                hidden = false
            } else if (!showDelay.running || showDelay.interval !== wait) {
                showDelay.interval = wait
                showDelay.restart()
            }
            return
        }
        showDelay.stop()
        if (!hidden && !hideDelay.running)
            hideDelay.restart()
    }

    // Task delegate changes can update screenRegion while the model is filtering.
    onScreenRegionChanged: Qt.callLater(publishFilterRegion)
    onShouldHideWhenIdleChanged: syncVisibility()
    onHoveredChanged: syncVisibility()
    onHeldChanged: syncVisibility()
    onImmediateRevealChanged: syncVisibility()
    onHasFullscreenChanged: syncVisibility()
    Component.onCompleted: {
        Qt.callLater(publishFilterRegion)
        syncVisibility()
    }

    Timer {
        id: showDelay
        interval: edge.revealDelay
        onTriggered: {
            if (edge.hovered || edge.held || edge.immediateReveal || !edge.shouldHideWhenIdle)
                edge.hidden = false
        }
    }

    Timer {
        id: hideDelay
        interval: Theme.delay.edgeHide
        onTriggered: {
            if (!edge.hovered && !edge.held && !edge.immediateReveal && edge.shouldHideWhenIdle)
                edge.hidden = true
        }
    }

    Loader {
        id: overlap
        active: (edge.dodgeWindows || (edge.alwaysHide && edge.fullscreenRevealDelay > 0))
            && edge.filterRegion.width > 0 && edge.filterRegion.height > 0
        sourceComponent: TaskManager.TasksModel {
            id: windows
            property bool hasWindow: false
            property bool hasFullscreen: false

            groupMode: TaskManager.TasksModel.GroupDisabled
            filterByCurrentVirtualDesktop: true
            filterByActivity: true
            activity: activities.currentActivity
            filterMinimized: true
            filterHidden: true
            screenGeometry: edge.screenGeometry
            filterByRegion: TaskManager.RegionFilterMode.Intersect
            regionGeometry: edge.filterRegion

            function updateOverlap() {
                const roles = TaskManager.AbstractTasksModel
                let foundWindow = false
                let foundFullscreen = false
                for (let row = 0; row < count; ++row) {
                    const index = makeModelIndex(row)
                    if (data(index, roles.IsWindow) && data(index, roles.AppPid) !== Quickshell.processId) {
                        foundWindow = true
                        if (data(index, roles.IsFullScreen))
                            foundFullscreen = true
                    }
                }
                hasWindow = foundWindow
                hasFullscreen = foundFullscreen
            }

            Component.onCompleted: updateOverlap()
            onCountChanged: Qt.callLater(updateOverlap)
            onDataChanged: Qt.callLater(updateOverlap)
            onModelReset: Qt.callLater(updateOverlap)
        }
    }

    TaskManager.ActivityInfo { id: activities }
}
