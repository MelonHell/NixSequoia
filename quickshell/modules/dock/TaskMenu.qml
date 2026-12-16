import QtQuick
import QtQml.Models
import Sequoia.Launcher
import qs.design
import qs.i18n
import qs.services
import qs.settings

DockMenu {
    id: menu
    required property TaskTile taskTile
    readonly property var desktopActions: taskTile.desktop?.actions ?? []
    readonly property bool canLaunch: taskTile.model.CanLaunchNewInstance || taskTile.model.IsLauncher
    readonly property int pointerHeight: Theme.size.tail
    property bool shiftHeld: false
    property var commands: ({})
    dock: taskTile.dock
    bottomPadding: padding + pointerHeight

    function popupForTile(tile: Item, modifiers: int) {
        shiftHeld = !!(modifiers & Qt.ShiftModifier)
        commands = WindowCommands.windowCommands(taskTile.index)
        popup(tile, Math.round(taskTile.tooltipAnchor.x - implicitWidth / 2), -implicitHeight - 5)
    }

    function updateShift(event) {
        shiftHeld = !!(event.modifiers & Qt.ShiftModifier)
    }

    // The popup itself receives keys before any menu row has focus.
    Connections {
        target: menu.contentItem?.parent?.Keys ?? null
        function onPressed(event) { menu.updateShift(event) }
        function onReleased(event) { menu.updateShift(event) }
    }

    Connections {
        target: menu.taskTile.tasks
        enabled: menu.visible
        function onDataChanged() { Qt.callLater(menu.refreshCommands) }
        function onCountChanged() { Qt.callLater(menu.refreshCommands) }
        function onModelReset() { Qt.callLater(menu.refreshCommands) }
    }

    function refreshCommands() {
        if (visible) commands = WindowCommands.windowCommands(taskTile.index)
    }

    background: Callout {
        radius: Theme.metrics.menuRadius
        tint: Theme.palette.surface.menu
        blurred: true
        tailX: menu.taskTile.tooltipAnchor.x - menu.x
    }

    component WindowCommand: ShellMenuItem {
        id: command
        required property string normalText
        required property string alternateText
        text: menu.shiftHeld ? alternateText : normalText
        implicitWidth: leftPadding + rightPadding + Math.max(normalLabel.advanceWidth, alternateLabel.advanceWidth)
        TextMetrics { id: normalLabel; font: command.font; text: command.normalText }
        TextMetrics { id: alternateLabel; font: command.font; text: command.alternateText }
    }

    ShellMenuItem {
        text: I18n.strings.newWindow
        visible: menu.canLaunch
        onTriggered: {
            PopupFocus.forget()
            menu.taskTile.tasks.requestNewInstance(menu.taskTile.task())
        }
    }
    DynamicMenu {
        host: menu
        offset: 1
        model: menu.desktopActions
        ShellMenuItem {
            required property var modelData
            text: modelData.name
            onTriggered: {
                PopupFocus.forget()
                ApplicationLauncher.launch(menu.taskTile.desktopId, modelData.id)
            }
        }
    }
    ShellMenuSeparator {
        visible: menu.canLaunch || menu.desktopActions.length > 0
    }
    ShellMenu {
        id: options
        title: I18n.strings.options
        Connections {
            target: options.contentItem?.parent?.Keys ?? null
            function onPressed(event) { menu.updateShift(event) }
            function onReleased(event) { menu.updateShift(event) }
        }
        ShellMenuItem {
            text: menu.taskTile.pinned ? I18n.strings.unpin : I18n.strings.pin
            enabled: !!String(menu.taskTile.launcher || "")
            onTriggered: {
                if (menu.taskTile.pinned) {
                    const url = String(menu.taskTile.launcher)
                    menu.taskTile.tasks.requestRemoveLauncher(menu.taskTile.launcher)
                    if (ShellPreferences.separators.includes(url))
                        ShellPreferences.setSeparators(ShellPreferences.separators.filter(value => value !== url))
                } else if (menu.taskTile.desktopId && menu.taskTile.desktop) {
                    TaskService.pin(menu.taskTile.desktopId)
                } else {
                    menu.taskTile.tasks.requestAddLauncher(menu.taskTile.launcher)
                }
            }
        }
        ShellMenuItem {
            text: menu.taskTile.separatorAfter ? I18n.strings.removeSeparator : I18n.strings.addSeparator
            visible: menu.taskTile.pinned
            onTriggered: {
                const url = String(menu.taskTile.launcher)
                ShellPreferences.setSeparators(menu.taskTile.separatorAfter
                    ? ShellPreferences.separators.filter(value => value !== url) : [...ShellPreferences.separators, url])
            }
        }
        ShellMenuItem { text: I18n.strings.dockSettings; onTriggered: menu.dock.configure() }
    }
    ShellMenuSeparator {
        visible: menu.taskTile.running
    }
    ShellMenuItem {
        text: I18n.strings.showAllWindows
        visible: menu.taskTile.running
        onTriggered: Qt.callLater(menu.taskTile.showWindows)
    }
    WindowCommand {
        normalText: I18n.strings.hide
        alternateText: I18n.strings.hideOthers
        visible: menu.taskTile.running
        enabled: menu.shiftHeld ? (menu.commands.hideOthers ?? false) : (menu.commands.hide ?? false)
        onTriggered: WindowCommands.hideWindows(menu.taskTile.index, menu.shiftHeld)
    }
    WindowCommand {
        normalText: I18n.strings.quit
        alternateText: I18n.strings.forceQuit
        visible: menu.taskTile.running
        enabled: menu.shiftHeld ? (menu.commands.forceQuit ?? false) : (menu.commands.quit ?? false)
        onTriggered: WindowCommands.quitWindows(menu.taskTile.index, menu.shiftHeld)
    }
}