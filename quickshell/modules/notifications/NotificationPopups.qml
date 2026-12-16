import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.design
import qs.services

ShellWindow {
    id: window
    property string lastFocusedScreen
    readonly property var screens: ScreenService.connectedScreens ?? []
    readonly property ShellScreen focusedScreen: ScreenService.activeScreen ?? null
    readonly property ShellScreen targetScreen: focusedScreen ?? screens.find(screen => screen.name === lastFocusedScreen) ?? screens[0] ?? null
    readonly property bool replying: {
        for (let i = 0; i < banners.count; i++) {
            if (banners.itemAt(i)?.item?.replying)
                return true
        }
        return false
    }

    readonly property bool keyboardActive: cards.Window.window?.active ?? false
    onReplyingChanged: {
        if (replying) {
            PopupFocus.open(window, targetScreen)
            if (keyboardActive) PopupFocus.capture(window)
        } else {
            PopupFocus.close(window)
        }
    }
    onKeyboardActiveChanged: if (keyboardActive && replying) PopupFocus.capture(window)
    Component.onDestruction: PopupFocus.close(window)

    onFocusedScreenChanged: {
        if (focusedScreen)
            lastFocusedScreen = focusedScreen.name
    }
    screen: targetScreen
    anchors { top: true; right: true }
    margins { top: Theme.metrics.menuBarHeight + 6; right: 8 }
    exclusionMode: ExclusionMode.Ignore
    // Overlay is drawn over fullscreen windows but also over the bar's popups, so only the banners that must show over them take it.
    layer: NotificationService.overlayBanners ? WlrLayer.Overlay : WlrLayer.Top
    namespace: "sequoia-notifications"
    keyboardFocus: replying ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    visible: targetScreen !== null && !NotificationCenterState.open && NotificationService.bannerIds.length > 0
    implicitWidth: Math.max(1, Math.min(Theme.metrics.notificationCardWidth + 2 * Theme.metrics.notificationSideInset,
        (targetScreen?.width ?? 1) - 2 * margins.right))
    implicitHeight: Math.max(1, Math.min(cards.implicitHeight, Math.floor((targetScreen?.height ?? 1) * 0.6)))

    Binding {
        target: NotificationService.popups
        property: "window"
        value: cards.Window.window
        when: window.visible
    }

    Flickable {
        id: viewport
        anchors.fill: parent
        contentWidth: width
        contentHeight: cards.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: cards
            x: Theme.metrics.notificationSideInset
            width: Math.max(1, viewport.width - 2 * x)
            spacing: 4

            Repeater {
                id: banners
                model: NotificationService.popups
                onItemRemoved: (index, item) => item.releaseTimeout()

                Loader {
                    id: banner

                    required property int index
                    required property var model
                    readonly property var updated: model?.updated
                    readonly property var notificationId: model?.notificationId
                    property var handledId: null
                    width: cards.width
                    height: item?.implicitHeight ?? 0
                    visible: active
                    active: NotificationService.bannerIds.includes(notificationId)
                        && !NotificationCenterState.open && window.targetScreen !== null

                    function refreshTimeout() {
                        if (!item)
                            return
                        const notification = NotificationService.indexForNotification(NotificationService.popups, index, notificationId)
                        if (!notification) return

                        if (handledId !== notificationId) {
                            releaseTimeout()
                            handledId = notificationId
                        }
                        NotificationService.playSound(notification, notificationId)
                        NotificationService.popups.stopTimeout(notification)
                        if (timer.running) timer.restart()
                    }

                    function releaseTimeout() {
                        if (handledId !== null) {
                            NotificationService.popups.startTimeout(handledId)
                            handledId = null
                        }
                    }

                    onUpdatedChanged: Qt.callLater(refreshTimeout)
                    onNotificationIdChanged: Qt.callLater(refreshTimeout)
                    onIndexChanged: if (handledId !== notificationId) Qt.callLater(refreshTimeout)
                    onActiveChanged: if (!active) releaseTimeout()
                    onLoaded: refreshTimeout()

                    sourceComponent: NotificationCard {
                        feed: NotificationService.popups
                        row: banner.index
                        entry: banner.model
                        popup: true
                    }

                    Timer {
                        id: timer
                        readonly property int requestedTimeout: banner.model?.timeout ?? 0
                        interval: requestedTimeout === -1 ? NotificationService.settings.popupTimeout : requestedTimeout
                        running: window.visible && !!banner.item && interval > 0 && !banner.item.hovered
                            && banner.handledId !== null && banner.handledId === banner.notificationId
                        onTriggered: {
                            const notification = NotificationService.indexForNotification(NotificationService.popups,
                                banner.index, banner.handledId)
                            NotificationService.expirePopup(notification)
                        }
                    }
                }
            }
        }
    }
}
