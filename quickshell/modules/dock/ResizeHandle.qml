import QtQuick
import qs.services
import qs.settings

Item {
    id: handle
    required property var dock
    anchors.bottom: parent.bottom
    width: handle.dock.metrics.sectionWidth; height: handle.dock.metrics.shelfHeight
    DockSeparator {
        anchors.horizontalCenter: parent.horizontalCenter
        y: topInset
        shelfHeight: handle.dock.metrics.shelfHeight
    }
    DockHold { dock: handle.dock; active: drag.pressed }
    MouseArea {
        id: drag
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.SizeVerCursor
        preventStealing: true
        property real pressFromBottom
        property int startSize
        onPressed: mouse => {
            pressFromBottom = handle.dock.height - handle.mapToItem(handle.dock.contentItem, mouse.x, mouse.y).y
            startSize = ShellPreferences.iconSize
        }
        onPositionChanged: mouse => {
            if (!pressed) return
            const currentFromBottom = handle.dock.height - handle.mapToItem(handle.dock.contentItem, mouse.x, mouse.y).y
            const delta = currentFromBottom - pressFromBottom
            ShellPreferences.setIconSize(handle.dock.metrics.clampPreference(startSize + Math.round(delta)))
        }
    }
    TapHandler { acceptedButtons: Qt.RightButton; onTapped: handle.dock.configure() }
}
