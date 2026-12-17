import QtQuick
import QtQuick.Layouts
import Quickshell
import org.kde.notificationmanager as KDE
import qs.design
import qs.i18n
import qs.services

StatusPopover {
    id: center
    required property ShellScreen targetScreen
    readonly property var feed: NotificationService.history
    readonly property bool hasHistory: history.count > 0
    readonly property int heightLimit: Math.max(76, Math.floor((targetScreen?.height ?? 720) - Theme.metrics.menuBarHeight - 80))

    chrome: false
    closeOnOpener: false
    preferredWidth: Theme.metrics.notificationCardWidth + 2 * Theme.metrics.notificationSideInset
    // Keep the transparent xdg_popup at a fixed integer height to avoid Wayland live-resize squishing.
    height: heightLimit + topPadding + bottomPadding

    onAboutToShow: NotificationService.openCenter(center)
    onAboutToHide: releaseCenter()
    onTargetScreenChanged: if (!targetScreen) close()
    Component.onDestruction: releaseCenter()

    function releaseCenter() {
        if (NotificationCenterState.activeCenter === center) NotificationCenterState.activeCenter = null
    }

    Connections {
        target: NotificationCenterState
        function onActiveCenterChanged() {
            if (center.visible && NotificationCenterState.activeCenter !== center) center.close()
        }
    }

    function setGroupExpanded(row: int, expanded: bool) {
        const index = feed.index(row, 0)
        if (!index.valid) return
        const group = feed.makePersistentModelIndex(feed.groupIndex(index))
        if (feed.setData(index, expanded, KDE.Notifications.IsGroupExpandedRole) && group.valid)
            history.positionViewAtIndex(group.row, ListView.Contain)
    }

    contentItem: FocusScope {
        id: body
        readonly property int maxListHeight: Math.max(1, height - footer.implicitHeight - 11)

        MouseArea {
            anchors.fill: parent
            onClicked: center.close()
        }

        ShellListView {
            id: history
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: center.hasHistory ? Math.min(body.maxListHeight, Math.max(75, Math.ceil(contentHeight))) : 0
            visible: center.hasHistory
            model: center.visible ? center.feed : null
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: false
            cacheBuffer: 360
            delegate: Item {
                id: historyRow
                required property int index
                required property var model
                readonly property bool group: !!model?.isGroup
                readonly property bool expanded: !!model?.isGroupExpanded
                readonly property int stackCount: !group && model?.isInGroup && !expanded ? model.groupChildrenCount : 1

                width: ListView.view?.width ?? 0
                height: group && !expanded ? 0 : Math.ceil(cell.height) + 7

                Loader {
                    id: cell
                    x: Theme.metrics.notificationSideInset
                    y: 4
                    width: Math.max(1, historyRow.width - 2 * x)
                    active: !historyRow.group || historyRow.expanded
                    sourceComponent: historyRow.group ? groupHeader : notification
                }

                Component {
                    id: groupHeader
                    RowLayout {
                        spacing: 6
                        height: Math.ceil(implicitHeight)
                        ShellText {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: historyRow.model?.applicationName || historyRow.model?.desktopEntry || I18n.strings.unknownNotificationSource
                            role: ShellText.Heading
                            elide: Text.ElideRight
                        }
                        CapsuleButton {
                            text: I18n.strings.showLess
                            onClicked: center.setGroupExpanded(historyRow.index, false)
                        }
                        CapsuleButton {
                            id: muteGroup
                            readonly property string desktopEntry: historyRow.model?.desktopEntry || ""
                            readonly property string notifyRc: historyRow.model?.notifyRcName || ""
                            readonly property string sourceLabel: historyRow.model?.applicationName || desktopEntry || I18n.strings.unknownNotificationSource
                            property bool muted: NotificationService.isSourceMuted(desktopEntry, notifyRc)
                            visible: NotificationService.canConfigureSource(desktopEntry, notifyRc)
                            round: true
                            symbol: "bellOff"
                            Accessible.name: muted
                                ? I18n.strings.unmuteNotificationSource.arg(sourceLabel)
                                : I18n.strings.muteNotificationSource.arg(sourceLabel)
                            ShellToolTip { visible: muteGroup.hovered; text: muteGroup.Accessible.name }
                            onClicked: {
                                NotificationService.toggleSourceMuted(desktopEntry, notifyRc)
                                muted = NotificationService.isSourceMuted(desktopEntry, notifyRc)
                            }
                        }
                        CapsuleButton {
                            id: clearGroup
                            round: true
                            symbol: "close"
                            enabled: !!historyRow.model?.closable
                            Accessible.name: I18n.strings.clearNotificationGroup
                            ShellToolTip { visible: clearGroup.hovered; text: clearGroup.Accessible.name }
                            onClicked: center.feed.close(center.feed.index(historyRow.index, 0))
                        }
                    }
                }

                Component {
                    id: notification
                    Item {
                        readonly property int stackDepth: Math.min(2, historyRow.stackCount - 1) * 5
                        height: Math.ceil(card.height) + stackDepth
                        Item {
                            visible: historyRow.stackCount > 1
                            anchors { left: parent.left; right: parent.right }
                            y: Math.ceil(card.height)
                            height: parent.stackDepth
                            clip: true
                            NotificationSurface {
                                visible: historyRow.stackCount > 2
                                anchors { left: parent.left; right: parent.right; leftMargin: 16; rightMargin: 16 }
                                y: -22
                                height: 32
                            }
                            NotificationSurface {
                                anchors { left: parent.left; right: parent.right; leftMargin: 8; rightMargin: 8 }
                                y: -27
                                height: 32
                            }
                        }
                        NotificationCard {
                            id: card
                            width: parent.width
                            entry: historyRow.model
                            feed: center.feed
                            row: historyRow.index
                            stackCount: historyRow.stackCount
                            showSource: !historyRow.model?.isInGroup || !historyRow.expanded || !!historyRow.model?.originName
                            onExpandGroup: center.setGroupExpanded(row, true)
                            onActiveFocusChanged: if (activeFocus) history.positionViewAtIndex(row, ListView.Contain)
                        }
                    }
                }
            }
        }

        NotificationSurface {
            id: emptyCard
            visible: !center.hasHistory
            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: Theme.metrics.notificationSideInset; rightMargin: Theme.metrics.notificationSideInset; topMargin: 4 }
            height: 68
            ShellText {
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: I18n.strings.noNotifications
                role: ShellText.Section
            }
        }

        RowLayout {
            id: footer
            anchors {
                top: center.hasHistory ? history.bottom : emptyCard.bottom
                topMargin: center.hasHistory ? 3 : 7
                horizontalCenter: parent.horizontalCenter
            }
            spacing: 6

            CapsuleButton {
                id: clearAll
                visible: center.hasHistory
                text: I18n.strings.clearAllNotifications
                onClicked: NotificationService.clearHistory()
                background: NotificationSurface {
                    radius: height / 2
                    hovered: clearAll.hovered || clearAll.down
                    keyboardFocus: clearAll.visualFocus
                }
            }

            CapsuleButton {
                id: settingsButton
                round: true
                symbol: "settings"
                Accessible.name: I18n.strings.notificationSettings
                ShellToolTip { visible: settingsButton.hovered; text: settingsButton.Accessible.name }
                onClicked: {
                    center.close()
                    NotificationService.openNotificationSettings()
                }
                background: NotificationSurface {
                    radius: height / 2
                    hovered: settingsButton.hovered || settingsButton.down
                    keyboardFocus: settingsButton.visualFocus
                }
            }
        }
    }
}
