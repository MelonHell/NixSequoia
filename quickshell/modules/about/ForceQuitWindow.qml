import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import qs.design
import qs.i18n
import qs.services

FloatingWindow {
    id: dialog
    property ShellScreen targetScreen: null
    property int selectedRow: -1
    property var runningApps: []

    visible: false
    color: "transparent"
    title: I18n.strings.forceQuitTitle
    implicitWidth: 340
    implicitHeight: 360
    minimumSize: Qt.size(340, 360)
    maximumSize: Qt.size(340, 360)
    BackgroundEffect.blurRegion: visible ? sheet.blurRegion : null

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
        screen = chosen
        refreshApps()
        if (minimized) minimized = false
        visible = true
        sheet.forceActiveFocus()
    }

    function close(): void {
        visible = false
        targetScreen = null
    }

    onClosed: targetScreen = null

    Connections {
        target: TaskService.tasks
        enabled: dialog.visible
        function onCountChanged() { Qt.callLater(dialog.refreshApps) }
        function onRowsInserted() { Qt.callLater(dialog.refreshApps) }
        function onRowsRemoved() { Qt.callLater(dialog.refreshApps) }
        function onModelReset() { Qt.callLater(dialog.refreshApps) }
    }

    Connections {
        target: ScreenService
        function onConnectedScreensChanged() {
            if (dialog.visible && !ScreenService.connectedScreens.includes(dialog.targetScreen))
                dialog.close()
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: dialog.visible
        onActivated: dialog.close()
    }

    GlassSurface {
        id: sheet
        focus: true
        anchors.fill: parent
        windowOrigin: Qt.point(0, 0)

        Keys.onEscapePressed: dialog.close()

        MouseArea {
            anchors.fill: parent
            onPressed: dialog.startSystemMove()
        }

        // Traffic light window buttons on the right, matching desktop ButtonsOnRight = "IAX" (Minimize, Maximize, Close).
        Row {
            anchors { right: parent.right; top: parent.top; rightMargin: 12; topMargin: 12 }
            spacing: 8
            z: 2

            HoverHandler { id: controlsHover }

            Rectangle {
                width: 12
                height: 12
                radius: height / 2
                color: Theme.palette.system.yellow

                StatusSymbol {
                    anchors.centerIn: parent
                    visible: controlsHover.hovered
                    symbol: "minimize"
                    scale: 0.55
                    color: Theme.palette.surface.content
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: dialog.minimized = true }
            }

            Rectangle { width: 12; height: 12; radius: height / 2; color: Theme.palette.state.strongBorder }

            Rectangle {
                width: 12
                height: 12
                radius: height / 2
                color: Theme.palette.system.red

                StatusSymbol {
                    anchors.centerIn: parent
                    visible: controlsHover.hovered
                    symbol: "close"
                    scale: 0.55
                    color: Theme.palette.surface.content
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: dialog.close() }
            }
        }

        ColumnLayout {
            anchors { fill: parent; topMargin: 32; bottomMargin: 14; leftMargin: 14; rightMargin: 14 }
            spacing: Theme.space.m

            ShellText {
                Layout.fillWidth: true
                text: I18n.strings.forceQuitTitle
                role: ShellText.Section
                horizontalAlignment: Text.AlignHCenter
            }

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
                    model: dialog.runningApps
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool chosen: dialog.selectedRow === modelData.row
                        width: appList.width
                        height: 36
                        radius: Theme.radius.row
                        color: chosen ? Theme.palette.selection.activeBackground : "transparent"

                        MouseArea {
                            anchors.fill: parent
                            onClicked: dialog.selectedRow = modelData.row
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
                    visible: dialog.runningApps.length === 0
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
                    enabled: dialog.selectedRow >= 0
                    leftPadding: 14
                    rightPadding: 14
                    height: 26
                    fill: enabled ? Theme.palette.control.accentFill : Theme.materials.floatingControlFill
                    onClicked: {
                        if (dialog.selectedRow >= 0) {
                            WindowCommands.quitWindows(dialog.selectedRow, true)
                            Qt.callLater(dialog.refreshApps)
                        }
                    }
                }
            }
        }
    }
}
