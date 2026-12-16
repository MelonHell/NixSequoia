import QtQuick
import QtQuick.Controls.Basic as Controls
import qs.design
import qs.i18n
import qs.services
import org.kde.taskmanager as TaskManager
import qs.settings

DockPopup {
    id: picker
    required property TaskTile taskTile
    owner: taskTile
    grabFocus: false
    readonly property int cardWidth: 176
    implicitWidth: Math.max(1, Math.min((ownerScreen?.width ?? 0) - 12, Math.min(4, taskTile.windows || 1) * cardWidth + 16))
    implicitHeight: 144
    property var rows: []
    function windowRows() {
        return TaskService.windowsAt(taskTile.index)
    }
    function refresh() {
        if (!visible) return
        const current = windowRows()
        if (!current.length) { close(); return }
        if (current.length !== rows.length || current.some((w, i) => w.uuid !== rows[i].uuid || w.title !== rows[i].title))
            rows = current.map(({uuid, title}) => ({uuid, title}))
    }
    function act(uuid, closeWindow) {
        // An application's rows can move between opening the preview and clicking a card.
        const window = windowRows().find(row => row.uuid === uuid)
        if (!window) return
        if (!closeWindow) PopupFocus.forget()
        close()
        if (closeWindow) taskTile.tasks.requestClose(window.index)
        else taskTile.tasks.requestActivate(window.index)
    }
    onVisibleChanged: {
        if (visible) refresh()
        else { rows = []; grabFocus = false }
    }
    onGrabFocusChanged: if (grabFocus) Qt.callLater(() => preview.currentItem?.focusCard())
    onRowsChanged: if (grabFocus) Qt.callLater(() => preview.currentItem?.focusCard())
    Connections {
        target: ShellPreferences
        function onWindowPreviewsChanged() {
            if (!picker.grabFocus && !ShellPreferences.windowPreviews) picker.close()
        }
    }
    Connections {
        target: picker.taskTile.tasks
        enabled: picker.visible
        function onDataChanged(first, last, changed) {
            const roles = TaskManager.AbstractTasksModel
            if (!changed.length || changed.some(role =>
                    [Qt.DisplayRole, roles.AppName, roles.IsGroupParent, roles.IsWindow, roles.WinIdList].includes(role)))
                Qt.callLater(picker.refresh)
        }
        function onRowsInserted() { Qt.callLater(picker.refresh) }
        function onRowsRemoved() { Qt.callLater(picker.refresh) }
        function onRowsMoved() { Qt.callLater(picker.refresh) }
        function onModelReset() { Qt.callLater(picker.refresh) }
        function onLayoutChanged() { Qt.callLater(picker.refresh) }
    }
    Timer {
        interval: Theme.delay.taskPreview
        running: picker.visible && !picker.grabFocus && !picker.taskTile.hovered && !previewHover.hovered
        onTriggered: picker.close()
    }
    Item {
        anchors.fill: parent
        z: 1
        HoverHandler { id: previewHover; blocking: false }
    }
    ShellListView {
        id: preview
        anchors.fill: parent
        anchors.margins: 8
        clip: true
        orientation: ListView.Horizontal
        model: picker.rows
        keyNavigationEnabled: picker.grabFocus
        onCurrentItemChanged: if (picker.grabFocus) currentItem?.focusCard()
        delegate: Item {
            id: card
            required property var modelData
            required property int index
            width: picker.cardWidth
            height: 120
            function focusCard() { activate.forceActiveFocus(Qt.TabFocusReason) }
            function reveal() { preview.positionViewAtIndex(index, ListView.Contain) }
            WindowThumbnail {
                anchors { fill: parent; bottomMargin: 26; margins: 4 }
                uuid: card.modelData.uuid
                icon: picker.taskTile.icon
                capture: picker.visible && ShellPreferences.windowPreviews
                    && card.x + card.width > preview.contentX && card.x < preview.contentX + preview.width
            }
            ShellText {
                anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 4 }
                text: card.modelData.title
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }
            Controls.AbstractButton {
                id: activate
                anchors.fill: parent
                Accessible.name: card.modelData.title
                onClicked: picker.act(card.modelData.uuid, false)
                Keys.onReturnPressed: clicked()
                Keys.onEnterPressed: clicked()
                onActiveFocusChanged: {
                    if (!activeFocus) return
                    preview.currentIndex = card.index
                    card.reveal()
                }
                background: Rectangle {
                    radius: Theme.metrics.controlRadius
                    color: "transparent"
                    border.width: activate.visualFocus ? 2 : 0
                    border.color: Theme.palette.control.accent
                }
            }
            CapsuleButton {
                anchors.right: parent.right
                round: true
                symbol: "close"
                text: I18n.strings.closeWindow
                Accessible.name: text + " · " + card.modelData.title
                onClicked: picker.act(card.modelData.uuid, true)
                Keys.onReturnPressed: clicked()
                Keys.onEnterPressed: clicked()
                onActiveFocusChanged: if (activeFocus) card.reveal()
            }
        }
    }
}
