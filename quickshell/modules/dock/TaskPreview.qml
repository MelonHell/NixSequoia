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
    callout: true
    grabFocus: true
    readonly property int cardWidth: 176
    implicitWidth: Math.max(1, Math.min((ownerScreen?.width ?? 0) - 12, Math.min(4, taskTile.windows || 1) * cardWidth + 16))
    implicitHeight: 144 + tailHeight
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
        else rows = []
    }
    onRowsChanged: if (visible && grabFocus) Qt.callLater(() => preview.currentItem?.focusCard())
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
    ShellListView {
        id: preview
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            margins: 8
            bottomMargin: 8 + picker.tailHeight
        }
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
            height: 128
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
                hoverEnabled: true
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
                    radius: Theme.radius.field
                    color: activate.down ? Theme.palette.state.pressed
                        : (activate.hovered ? Theme.palette.state.hover : "transparent")
                    border.width: activate.visualFocus ? 2 : 0
                    border.color: Theme.palette.control.accent
                }
            }
            // macOS traffic-light red close button matching window titlebars.
            Controls.AbstractButton {
                id: closeButton
                anchors { top: parent.top; right: parent.right; topMargin: 2; rightMargin: 2 }
                width: 22
                height: 22
                hoverEnabled: true
                Accessible.name: I18n.strings.closeWindow + " · " + card.modelData.title
                onClicked: picker.act(card.modelData.uuid, true)
                Keys.onReturnPressed: clicked()
                Keys.onEnterPressed: clicked()
                onActiveFocusChanged: if (activeFocus) card.reveal()
                background: Item {
                    Rectangle {
                        id: trafficDot
                        anchors.centerIn: parent
                        width: 14
                        height: 14
                        radius: width / 2
                        color: closeButton.down ? Qt.darker(Theme.palette.system.red, 1.18)
                            : (closeButton.hovered ? Qt.lighter(Theme.palette.system.red, 1.08)
                                : Theme.palette.system.red)
                        border.width: closeButton.visualFocus ? 2 : 1
                        border.color: closeButton.visualFocus ? Theme.palette.control.accent
                            : (Theme.scheme.dark ? "#1AFFFFFF" : "#29000000")
                        Behavior on color { ColorAnimation { duration: Theme.motion.instant } }

                        Item {
                            anchors.centerIn: parent
                            width: 8
                            height: 8
                            opacity: (closeButton.hovered || closeButton.down || closeButton.visualFocus) ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.motion.instant } }
                            Rectangle {
                                anchors.centerIn: parent
                                width: 8
                                height: 1.5
                                radius: height / 2
                                rotation: 45
                                color: "#990200"
                                antialiasing: true
                            }
                            Rectangle {
                                anchors.centerIn: parent
                                width: 8
                                height: 1.5
                                radius: height / 2
                                rotation: -45
                                color: "#990200"
                                antialiasing: true
                            }
                        }
                    }
                }
            }
        }
    }
}
