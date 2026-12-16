import QtQuick
import Quickshell
import org.kde.taskmanager as TaskManager

Scope {
    id: edge
    required property rect screenRegion
    property rect screenGeometry: Qt.rect(0, 0, 0, 0)
    property bool dodgeWindows: false
    property bool alwaysHide: false
    property bool hovered: false
    property bool held: false
    readonly property bool hidden: hideDelay.expired
    readonly property int revealThickness: 2
    readonly property int transitionDuration: 160
    property rect filterRegion: Qt.rect(0, 0, 0, 0)

    function publishFilterRegion() {
        filterRegion = screenRegion
    }

    // Task delegate changes can update screenRegion while the model is filtering.
    onScreenRegionChanged: Qt.callLater(publishFilterRegion)
    Component.onCompleted: Qt.callLater(publishFilterRegion)

    readonly property bool hideRequested: !hovered && !held && (alwaysHide || overlap.item?.hasWindow === true)
    onHideRequestedChanged: {
        if (!hideRequested) hideDelay.expired = false
    }

    Timer {
        id: hideDelay
        property bool expired: false
        interval: 320
        running: edge.hideRequested
        onTriggered: expired = true
    }

    Loader {
        id: overlap
        active: edge.dodgeWindows && edge.filterRegion.width > 0 && edge.filterRegion.height > 0
        sourceComponent: TaskManager.TasksModel {
            id: windows
            property bool hasWindow: false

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
                for (let row = 0; row < count; ++row) {
                    const index = makeModelIndex(row)
                    if (data(index, roles.IsWindow) && data(index, roles.AppPid) !== Quickshell.processId) {
                        hasWindow = true
                        return
                    }
                }
                hasWindow = false
            }

            Component.onCompleted: updateOverlap()
            onCountChanged: Qt.callLater(updateOverlap)
            onDataChanged: Qt.callLater(updateOverlap)
            onModelReset: Qt.callLater(updateOverlap)
        }
    }

    TaskManager.ActivityInfo { id: activities }
}
