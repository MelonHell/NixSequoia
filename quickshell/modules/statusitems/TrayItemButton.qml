import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.design

StatusButton {
    id: button
    required property SystemTrayItem modelData
    required property bool tooltipEnabled
    property TrayMenu contextMenu
    signal menuRequested()
    signal itemActivated()
    signal hideToggleRequested()
    readonly property string tooltipDescription: {
        const description = modelData?.tooltipDescription?.trim() ?? ""
        return description === text ? "" : description
    }
    readonly property bool tooltipEligible: tooltipEnabled && visible && hovered && !selected && !pressed && text.length > 0
    imageSource: modelData?.icon || Quickshell.iconPath("application-x-executable")
    text: modelData?.tooltipTitle?.trim() || modelData?.title?.trim() || modelData?.id || ""
    selected: contextMenu?.visible ?? false
    activeFocusOnTab: true
    background: BarButtonBackground { active: button.selected || button.visualFocus }

    function activateItem() {
        if (modelData?.onlyMenu) {
            showMenu()
        } else {
            modelData?.activate()
            itemActivated()
        }
    }

    function showMenu() {
        if (!modelData?.hasMenu) return
        if (contextMenu) contextMenu.toggleBelow(button, 0)
        else menuRequested()
    }

    onClicked: activateItem()
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))) {
            showMenu()
            event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            activateItem()
            event.accepted = true
        }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                if (mouse.modifiers & Qt.ShiftModifier) button.hideToggleRequested()
                else button.showMenu()
            } else {
                button.modelData?.secondaryActivate()
                button.itemActivated()
            }
        }
    }
    WheelHandler {
        onWheel: event => {
            const horizontal = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y)
            button.modelData?.scroll(horizontal ? event.angleDelta.x : event.angleDelta.y, horizontal)
            event.accepted = true
        }
    }
}
