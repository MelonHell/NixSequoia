import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.design
import qs.i18n
import qs.services
import qs.settings

Row {
    id: tray
    required property real availableWidth
    required property ShellScreen screen
    required property Item panelContent
    required property StatusPopupController controller
    property alias overflowButton: overflowButton
    property SystemTrayItem overflowMenuItem
    property bool openingOverflowMenu: false
    readonly property bool menuVisible: overflowButton.selected || customizeMenu.visible
        || Array.from(children).some(child => child instanceof TrayItemButton && child.selected)
    readonly property int cellWidth: overflowButton.implicitWidth
    function itemKey(item): string {
        return item?.id || item?.title || ""
    }
    function toggleItemHidden(key: string): void {
        if (!key) return
        const hidden = Array.from(ShellPreferences.trayHidden)
        const idx = hidden.indexOf(key)
        if (idx >= 0) hidden.splice(idx, 1)
        else hidden.push(key)
        ShellPreferences.setTrayHidden(hidden)
    }
    readonly property var items: {
        const raw = Array.from(SystemTray.items.values)
        const order = ShellPreferences.trayOrder
        if (!order || order.length === 0) return raw
        return raw.slice().sort((a, b) => {
            const ia = order.indexOf(itemKey(a))
            const ib = order.indexOf(itemKey(b))
            if (ia < 0 && ib < 0) return 0
            if (ia < 0) return 1
            if (ib < 0) return -1
            return ia - ib
        })
    }
    readonly property var activeItems: items.filter(item =>
        item.status !== Status.Passive && !ShellPreferences.trayHidden.includes(itemKey(item)))
    readonly property int columns: Math.max(0, Math.floor(availableWidth / cellWidth))
    readonly property int inlineCount: activeItems.length === items.length && items.length <= columns
        ? items.length : Math.min(activeItems.length, Math.max(0, columns - 1))

    Repeater {
        model: ScriptModel { values: tray.activeItems.slice(0, tray.inlineCount) }
        TrayItemButton {
            id: inlineButton
            width: tray.cellWidth
            tooltipEnabled: !tray.menuVisible
            contextMenu: TrayMenu {
                id: inlineMenu
                readonly property bool keyboardActive: contentItem?.Window.window?.active ?? false
                trayHandle: inlineButton.modelData?.menu ?? null
                onKeyboardActiveChanged: if (keyboardActive && visible) tray.controller.capture(inlineMenu)
                onAboutToShow: tray.controller.show(inlineMenu)
                onOpened: if (keyboardActive) tray.controller.capture(inlineMenu)
                onClosed: tray.controller.hide(inlineMenu)
                Component.onDestruction: tray.controller?.hide(inlineMenu)
            }
            onTooltipEligibleChanged: if (tooltipEligible) tooltip.owner = inlineButton
            onHideToggleRequested: tray.toggleItemHidden(tray.itemKey(modelData))
        }
    }

    PopoverButton {
        id: overflowButton
        host: tray.controller
        autoToggle: false
        visible: hiddenItems.values.length > 0
        symbol: "trayOverflow"
        text: I18n.strings.trayOverflow
        popover: overflow
        selected: overflow.visible || tray.openingOverflowMenu || overflowMenu.visible || customizeMenu.visible
        onClicked: {
            if (customizeMenu.visible) customizeMenu.close()
            else if (overflowMenu.visible) overflowMenu.close()
            else if (overflow.visible) overflow.close()
            else if (!tray.openingOverflowMenu) overflow.open()
        }
        onVisibleChanged: {
            if (!visible) {
                overflow.close()
                overflowMenu.close()
                customizeMenu.close()
            }
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onClicked: {
                if (overflow.visible) overflow.close()
                if (overflowMenu.visible) overflowMenu.close()
                customizeMenu.toggleBelow(overflowButton)
            }
        }
        ShellMenu {
            id: customizeMenu
            readonly property bool keyboardActive: contentItem?.Window.window?.active ?? false
            onKeyboardActiveChanged: if (keyboardActive && visible) tray.controller.capture(customizeMenu)
            onAboutToShow: tray.controller.show(customizeMenu)
            onOpened: if (keyboardActive) tray.controller.capture(customizeMenu)
            onClosed: tray.controller.hide(customizeMenu)
            Component.onDestruction: tray.controller?.hide(customizeMenu)
            ShellMenuItem {
                text: I18n.strings.trayShowInBar
                enabled: false
            }
            ShellMenuSeparator {}
            DynamicMenu {
                host: customizeMenu
                offset: 2
                model: tray.items
                ShellMenuItem {
                    id: trayEntry
                    required property SystemTrayItem modelData
                    readonly property string entryKey: tray.itemKey(modelData)
                    readonly property bool shown: !ShellPreferences.trayHidden.includes(entryKey)
                    text: modelData?.tooltipTitle?.trim() || modelData?.title?.trim() || entryKey
                    checkable: true
                    checked: shown
                    onTriggered: {
                        tray.toggleItemHidden(entryKey)
                        checked = Qt.binding(() => !ShellPreferences.trayHidden.includes(entryKey))
                    }
                }
            }
            ShellMenuSeparator {}
            ShellMenuItem {
                text: I18n.strings.trayShowAll
                enabled: ShellPreferences.trayHidden.length > 0
                onTriggered: ShellPreferences.setTrayHidden([])
            }
        }
        TrayMenu {
            id: overflowMenu
            readonly property bool keyboardActive: contentItem?.Window.window?.active ?? false
            trayHandle: tray.overflowMenuItem?.hasMenu ? tray.overflowMenuItem.menu : null
            onTrayHandleChanged: if (!trayHandle && visible) close()
            onKeyboardActiveChanged: if (keyboardActive && visible) tray.controller.capture(overflowMenu)
            onAboutToShow: tray.controller.show(overflowMenu)
            onOpened: if (keyboardActive) tray.controller.capture(overflowMenu)
            Component.onDestruction: tray.controller?.hide(overflowMenu)
            onClosed: Qt.callLater(() => {
                if (!visible) tray.controller.hide(overflowMenu)
                if (!visible && !tray.openingOverflowMenu) tray.overflowMenuItem = null
            })
        }
    }

    ScriptModel {
        id: hiddenItems
        values: {
            const inline = tray.activeItems.slice(0, tray.inlineCount)
            return tray.items.filter(item => !inline.includes(item))
        }
    }

    TrayTooltip { id: tooltip; targetScreen: tray.screen; panelContent: tray.panelContent; overflowPopover: overflow }

    StatusPopover {
        id: overflow
        onOpened: grid.currentItem?.forceActiveFocus()
        onClosed: {
            grid.currentIndex = 0
            if (tray.openingOverflowMenu) Qt.callLater(() => {
                // Open from the panel after the grid's popup window releases its grab.
                if (overflowButton.visible && overflowMenu.trayHandle) {
                    overflowMenu.popupBelow(overflowButton, 0)
                } else {
                    tray.controller.hide(overflowMenu)
                    tray.overflowMenuItem = null
                }
                tray.openingOverflowMenu = false
            })
        }

        contentItem: ShellGridView {
            id: grid
            readonly property int columnCount: Math.max(1, Math.min(6, hiddenItems.values.length))
            implicitWidth: columnCount * cellWidth
            implicitHeight: Math.min(Math.ceil(count / columnCount) * cellHeight,
                Math.max(cellHeight, Math.floor(((tray.screen?.height ?? 0) - 90) / cellHeight) * cellHeight))
            cellWidth: tray.cellWidth
            cellHeight: overflowButton.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: true
            model: hiddenItems
            onCurrentItemChanged: if (overflow.opened) currentItem?.forceActiveFocus()
            delegate: TrayItemButton {
                id: overflowItem
                required property int index
                width: grid.cellWidth
                tooltipEnabled: overflow.opened && !grid.moving
                onActiveFocusChanged: if (activeFocus) grid.currentIndex = index
                onTooltipEligibleChanged: if (tooltipEligible) tooltip.owner = overflowItem
                onItemActivated: {
                    PopupFocus.forget()
                    overflow.close()
                }
                onMenuRequested: {
                    tray.overflowMenuItem = modelData
                    tray.openingOverflowMenu = true
                    tray.controller.show(overflowMenu)
                    overflow.close()
                }
                onHideToggleRequested: {
                    tray.toggleItemHidden(tray.itemKey(modelData))
                    overflow.close()
                }
            }
        }
    }
}
