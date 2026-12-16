import QtQuick
import Sequoia.Material
import Quickshell
import Quickshell.Wayland
import qs.design
import qs.i18n
import qs.services
import qs.modules.controlcenter
import qs.modules.statusitems

ShellWindow {
    id: panel
    signal applicationsRequested()
    signal searchRequested()
    anchors { top: true; left: true; right: true }
    // Keep the popup anchor's transparent row inside the layer surface.
    implicitHeight: Theme.metrics.menuBarHeight + 1
    // Maximized windows can reach the bar's resting area in either visibility state.
    exclusiveZone: 0
    contentItem.clip: true
    namespace: "dock"
    // Native popups get keyboard input through their own grab, and an open panel would clear the active window,
    // so the panel takes the keyboard only while a menu session lasts: it keeps Qt active when hovering between headings.
    keyboardFocus: appBar.menuSession ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: Region {
        width: panel.width
        height: Math.max(autoHide.revealThickness, barRegion.height)
    }
    BackgroundEffect.blurRegion: barRegion.height > 0 ? barRegion : null

    Region {
        id: barRegion
        width: panel.width
        height: Math.max(0, Math.round(bar.height + bar.y))
    }
    EdgeAutoHide {
        id: autoHide
        screenGeometry: panel.screen
            ? Qt.rect(panel.screen.x, panel.screen.y, panel.screen.width, panel.screen.height)
            : Qt.rect(0, 0, 0, 0)
        screenRegion: panel.screen ? Qt.rect(panel.screen.x, panel.screen.y, panel.screen.width, Theme.metrics.menuBarHeight)
            : Qt.rect(0, 0, 0, 0)
        dodgeWindows: true
        hovered: hover.hovered || pointerPresence.hovered
        held: popupController.held
    }
    HoverHandler { id: hover; parent: panel.contentItem; blocking: false }
    // A native popup grab can suppress Enter even when its closing click reaches the bar.
    PointerPresence {
        id: pointerPresence
        width: panel.width
        height: Theme.metrics.menuBarHeight
    }

    StatusPopupController {
        id: popupController
        screen: panel.screen
        panelContent: panel.contentItem
    }

    // The network indicator is not a PopoverButton: it opens the control center from its own anchor.
    StatusPopoverAnchor {
        id: networkAnchor
        host: popupController
        button: systemIndicators.networkButton
    }

    Rectangle {
        id: bar
        width: parent.width
        height: Theme.metrics.menuBarHeight
        y: autoHide.hidden ? -height : 0
        color: Theme.materials.menuBarTint
        Behavior on y { NumberAnimation { duration: autoHide.transitionDuration; easing.type: Easing.OutCubic } }

        Flickable {
            id: headings
            anchors { left: parent.left; leftMargin: appBar.labelGap / 2; right: indicators.left; rightMargin: 4; top: parent.top; bottom: parent.bottom }
            clip: true
            contentWidth: appBar.implicitWidth
            boundsBehavior: Flickable.StopAtBounds
            ApplicationBar {
                id: appBar
                popupController: popupController
                onApplicationsRequested: panel.applicationsRequested()
                onImplicitWidthChanged: {
                    const maxScroll = Math.max(0, implicitWidth - headings.width)
                    if (headings.contentX > maxScroll) headings.contentX = maxScroll
                }
            }
        }
        Row {
            id: indicators
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            StatusTray {
                id: tray
                // Keep room for application headings, capped so the tray can use half the panel.
                availableWidth: {
                    const remaining = bar.width - indicators.anchors.rightMargin - fixedIndicators.width
                    const headingsWidth = headings.anchors.leftMargin + headings.anchors.rightMargin
                        + Math.min(appBar.implicitWidth, bar.width / 2)
                    return Math.max(Math.min(cellWidth, remaining), remaining - headingsWidth)
                }
                screen: panel.screen
                panelContent: panel.contentItem
                controller: popupController
            }
            Row {
                id: fixedIndicators
                FileOperationsButton { id: operationsButton; host: popupController }
                RemovableDevicesButton { id: devicesButton; host: popupController }
                VolumeButton { id: volumeButton; host: popupController }
                StatusIndicators {
                    id: systemIndicators
                    readonly property var currentLayout: layouts.keyboard.layoutsList[layouts.keyboard.layout]

                    spacing: 0
                    buttonPadding: 7
                    highlightOnHover: false
                    layoutVisible: layouts.keyboard.layoutsList.length > 1
                    layoutLabel: {
                        const display = currentLayout?.displayName?.trim() || ""
                        const shortName = currentLayout?.shortName?.trim() || ""
                        if (!display && shortName.toLowerCase() === "us") return "U.S."
                        return (display || shortName).toUpperCase()
                    }
                    layoutDescription: currentLayout?.longName?.trim() || layoutLabel || I18n.strings.keyboardLayouts
                    layoutAccessibleName: layoutLabel
                        ? I18n.strings.keyboardLayoutAccessible.arg(layoutDescription) : layoutDescription
                    batteryAccessibleName: I18n.strings.batteryAccessible.arg(batteryPercent)
                    layoutSelected: layouts.visible
                    batteryPercent: SystemStatus.battery.isPresent && SystemStatus.battery.isLaptopBattery
                        ? Math.round(SystemStatus.battery.percentage * 100) : -1
                    batterySelected: power.visible
                    networkKind: NetworkStatus.networkIcon
                    networkLabel: I18n.networkName(NetworkStatus.networkName, NetworkStatus.networkIcon)
                    networkLevel: networkKind === "wifi" && NetworkStatus.network
                        ? Math.ceil(NetworkStatus.network.signalStrength * 4) : -1
                    networkSelected: controlCenter.visible && controlCenter.opener === networkAnchor

                    onLayoutRequested: button => layouts.toggleBelow(button)
                    onBatteryRequested: button => power.toggleBelow(button)
                    onNetworkRequested: controlCenter.toggleFrom(networkAnchor, NetworkStatus.detailPage)

                    KeyboardLayoutMenu {
                        id: layouts
                        readonly property bool keyboardActive: contentItem?.Window.window?.active ?? false
                        onKeyboardActiveChanged: if (keyboardActive && visible) popupController.capture(layouts)
                        onAboutToShow: popupController.show(layouts)
                        onOpened: if (keyboardActive) popupController.capture(layouts)
                        onClosed: popupController.hide(layouts)
                        Component.onDestruction: popupController.hide(layouts)
                    }
                    ShellMenu {
                        id: power
                        readonly property bool keyboardActive: contentItem?.Window.window?.active ?? false
                        onKeyboardActiveChanged: if (keyboardActive && visible) popupController.capture(power)
                        onAboutToShow: popupController.show(power)
                        onOpened: if (keyboardActive) popupController.capture(power)
                        onClosed: popupController.hide(power)
                        Component.onDestruction: popupController.hide(power)
                        ShellMenuItem { text: I18n.strings.battery.arg(systemIndicators.batteryPercent); enabled: false }
                        ShellMenuItem { text: I18n.strings.powerSettings; onTriggered: SystemStatus.settings("kcm_powerdevilprofilesconfig") }
                    }
                }
                StatusButton { symbol: "search"; text: I18n.strings.search; onClicked: panel.searchRequested() }
                CaptureActivityButton {
                    id: captureButton
                    host: popupController
                }
                PopoverButton {
                    id: controlButton
                    host: popupController
                    autoToggle: false
                    symbol: "controls"
                    text: I18n.strings.controlCenter
                    selected: controlCenter.visible && controlCenter.opener === anchor
                    onClicked: controlCenter.toggleFrom(anchor, "overview")
                    popover: ControlCenter {
                        id: controlCenter
                        defaultAnchor: controlButton.anchor
                    }
                }
                ClockButton {
                    id: clockButton
                    host: popupController
                    targetScreen: panel.screen
                    onPopupClosedByPointer: Qt.callLater(pointerPresence.retainHover)
                }
            }
        }
    }
}
