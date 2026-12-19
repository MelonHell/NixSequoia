import QtQuick
import QtQuick.Layouts
import Quickshell
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import qs.design
import qs.i18n
import qs.services

Scope {
    id: root
    property ShellScreen targetScreen: null
    property bool open: false
    property int sessionId: 0
    property int selectedRow: -1
    property var runningApps: []

    function refreshApps(): void {
        const tasks = TaskService.tasks
        const roles = TaskManager.AbstractTasksModel
        const list = []
        for (let row = 0; row < tasks.count; ++row) {
            const idx = tasks.makeModelIndex(row)
            const windows = TaskService.windowsAt(row)
            if (!windows.length) continue
            const name = tasks.data(idx, roles.AppName) || tasks.data(idx, Qt.DisplayRole) || ""
            const icon = tasks.data(idx, Qt.DecorationRole) || "application-x-executable"
            list.push({ row, name, icon, count: windows.length })
        }
        runningApps = list
        if (!list.some(item => item.row === selectedRow))
            selectedRow = list.length > 0 ? list[0].row : -1
    }

    function openOn(target: ShellScreen): void {
        const chosen = target ?? ScreenService.activeScreen ?? ScreenService.connectedScreens[0] ?? null
        if (!chosen) return
        PopupFocus.forget()
        targetScreen = chosen
        refreshApps()
        const id = ++sessionId
        if (open) {
            open = false
            Qt.callLater(() => {
                if (root.sessionId === id && root.targetScreen)
                    root.open = true
            })
        } else {
            open = true
        }
    }

    function close(): void {
        ++sessionId
        open = false
        targetScreen = null
    }

    function closeIfCurrent(id: int): void {
        if (root.sessionId === id)
            root.close()
    }

    Connections {
        target: TaskService.tasks
        enabled: root.open
        function onCountChanged() { Qt.callLater(root.refreshApps) }
        function onRowsInserted() { Qt.callLater(root.refreshApps) }
        function onRowsRemoved() { Qt.callLater(root.refreshApps) }
        function onModelReset() { Qt.callLater(root.refreshApps) }
    }

    Connections {
        target: ScreenService
        function onConnectedScreensChanged() {
            if (root.open && !ScreenService.connectedScreens.includes(root.targetScreen))
                root.close()
        }
    }

    LazyLoader {
        active: root.open

        FloatingWindow {
            id: dialog
            readonly property int windowSession: root.sessionId

            visible: true
            screen: root.targetScreen
            color: Theme.palette.surface.toolbar
            title: I18n.strings.forceQuitTitle
            implicitWidth: 340
            implicitHeight: 336
            minimumSize: Qt.size(340, 336)
            maximumSize: Qt.size(340, 336)

            function requestClose(): void {
                const sid = dialog.windowSession
                Qt.callLater(() => root.closeIfCurrent(sid))
            }

            onClosed: requestClose()
            Component.onCompleted: sheet.forceActiveFocus()

            Shortcut {
                sequence: "Escape"
                enabled: dialog.visible
                onActivated: dialog.requestClose()
            }

            Item {
                id: sheet
                focus: true
                anchors.fill: parent

                Keys.onEscapePressed: dialog.requestClose()

                MouseArea {
                    anchors.fill: parent
                    onPressed: dialog.startSystemMove()
                }

                ColumnLayout {
                    anchors { fill: parent; topMargin: 10; bottomMargin: 14; leftMargin: 14; rightMargin: 14 }
                    spacing: Theme.space.m

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Theme.radius.field
                        color: Theme.materials.floatingInputTint
                        border.width: 1
                        border.color: Theme.palette.state.border
                        clip: true

                        ShellListView {
                            id: appList
                            anchors { fill: parent; margins: 4 }
                            model: root.runningApps
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool chosen: root.selectedRow === modelData.row
                                width: appList.width
                                height: 36
                                radius: Theme.radius.row
                                color: chosen ? Theme.palette.selection.activeBackground : "transparent"

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: root.selectedRow = modelData.row
                                }

                                RowLayout {
                                    anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                    spacing: Theme.space.m

                                    Kirigami.Icon {
                                        Layout.preferredWidth: 22
                                        Layout.preferredHeight: 22
                                        source: modelData.icon
                                        fallback: "application-x-executable"
                                    }

                                    ShellText {
                                        Layout.fillWidth: true
                                        text: modelData.name
                                        color: chosen ? Theme.palette.selection.foreground : Theme.palette.text.label
                                        elide: Text.ElideRight
                                    }

                                    ShellText {
                                        visible: modelData.count > 1
                                        text: String(modelData.count)
                                        role: ShellText.Caption
                                        color: chosen ? Theme.palette.selection.foreground : Theme.palette.text.secondaryLabel
                                    }
                                }
                            }
                        }

                        ShellText {
                            anchors.centerIn: parent
                            visible: root.runningApps.length === 0
                            text: I18n.strings.forceQuitEmpty
                            color: Theme.palette.text.secondaryLabel
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.space.s

                        ShellText {
                            Layout.fillWidth: true
                            text: I18n.strings.forceQuitHint
                            role: ShellText.Caption
                            color: Theme.palette.text.secondaryLabel
                            wrapMode: Text.Wrap
                        }

                        ShellButton {
                            text: I18n.strings.forceQuit
                            enabled: root.selectedRow >= 0
                            leftPadding: 14
                            rightPadding: 14
                            height: 26
                            fill: enabled ? Theme.palette.control.accentFill : Theme.materials.floatingControlFill
                            onClicked: {
                                if (root.selectedRow >= 0) {
                                    WindowCommands.quitWindows(root.selectedRow, true)
                                    Qt.callLater(root.refreshApps)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
