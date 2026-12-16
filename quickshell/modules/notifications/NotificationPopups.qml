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
    property int replyingCount: 0
    readonly property bool replying: replyingCount > 0
    property bool focusRequested: false
    readonly property int topInset: 4
    readonly property int maxHeight: Math.max(1, Math.floor((targetScreen?.height ?? 1) * 0.6))
    readonly property int visibleHeight: Math.min(height, Math.ceil(cards.implicitHeight + 2 * topInset))

    readonly property bool keyboardActive: cards.Window.window?.active ?? false
    onReplyingChanged: {
        if (replying) {
            focusRequested = !keyboardActive
            PopupFocus.open(window, targetScreen)
            if (keyboardActive) PopupFocus.capture(window)
        } else {
            focusRequested = false
            PopupFocus.close(window)
        }
    }
    onKeyboardActiveChanged: {
        if (keyboardActive && replying) {
            focusRequested = false
            PopupFocus.capture(window)
        }
    }
    Component.onDestruction: PopupFocus.close(window)

    onFocusedScreenChanged: {
        if (focusedScreen)
            lastFocusedScreen = focusedScreen.name
    }
    screen: targetScreen
    anchors { top: true; right: true }
    margins { top: Theme.metrics.menuBarHeight + 6 - topInset; right: 8 }
    exclusionMode: ExclusionMode.Ignore
    // Overlay is drawn over fullscreen windows but also over the bar's popups, so only the banners that must show over them take it.
    layer: NotificationService.overlayBanners ? WlrLayer.Overlay : WlrLayer.Top
    namespace: "sequoia-notifications"
    keyboardFocus: !replying ? WlrKeyboardFocus.None : focusRequested ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    visible: targetScreen !== null && !NotificationCenterState.open && NotificationService.bannerIds.length > 0
    // Keep the layer surface at a fixed height and mask input to active cards to avoid Wayland buffer/viewport squishing.
    implicitWidth: Math.max(1, Math.min(Theme.metrics.notificationCardWidth + 2 * Theme.metrics.notificationSideInset,
        (targetScreen?.width ?? 1) - 2 * margins.right))
    implicitHeight: maxHeight
    mask: Region {
        x: 0
        y: 0
        width: window.width
        height: window.visibleHeight
    }

    Binding {
        target: NotificationService.popups
        property: "window"
        value: cards.Window.window
        when: window.visible
    }

    Flickable {
        id: viewport
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: window.visibleHeight
        contentWidth: width
        contentHeight: Math.ceil(cards.implicitHeight) + 2 * window.topInset
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: cards
            x: Theme.metrics.notificationSideInset
            y: window.topInset
            width: Math.max(1, (viewport.width > 0 ? viewport.width : window.implicitWidth) - 2 * x)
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
                    readonly property bool bannerReplying: active && !!(item?.replying)
                    property bool countedReplying: false
                    property var handledId: null
                    width: cards.width
                    height: Math.ceil(item?.implicitHeight ?? 0)
                    visible: active
                    active: NotificationService.bannerIds.includes(notificationId)
                        && !NotificationCenterState.open && window.targetScreen !== null

                    onBannerReplyingChanged: {
                        if (bannerReplying === countedReplying) return
                        countedReplying = bannerReplying
                        window.replyingCount += bannerReplying ? 1 : -1
                    }
                    Component.onDestruction: {
                        if (countedReplying) {
                            countedReplying = false
                            window.replyingCount -= 1
                        }
                    }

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
                    onActiveChanged: {
                        if (active) return
                        if (window.targetScreen === null) releaseTimeout()
                        else handledId = null
                    }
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
