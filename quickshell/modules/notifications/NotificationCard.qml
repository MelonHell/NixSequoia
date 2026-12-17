import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import Quickshell
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as KDE
import qs.design
import qs.i18n
import qs.services

FocusScope {
    id: card
    required property var entry
    required property var feed
    required property int row
    property bool popup
    property int stackCount: 1
    property bool showSource: true
    signal expandGroup()

    readonly property bool hovered: pointer.hovered || replying || sourceMenu.visible
    readonly property bool replying: replyTarget !== null && canReply
    readonly property bool critical: entry?.urgency === KDE.Notifications.CriticalUrgency
    readonly property string sourceName: entry?.applicationName || entry?.desktopEntry || I18n.strings.unknownNotificationSource
    readonly property string sourceDesktopEntry: entry?.desktopEntry || ""
    readonly property string sourceNotifyRc: entry?.notifyRcName || ""
    readonly property bool canConfigureSource: NotificationService.canConfigureSource(sourceDesktopEntry, sourceNotifyRc)
    readonly property string sourceIcon: entry?.applicationIconName || entry?.iconName || "dialog-information"
    readonly property string attachmentImageUrl: {
        const urls = entry?.urls
        if (!urls || !urls.length) return ""
        for (let i = 0; i < urls.length; i++) {
            const value = String(urls[i] || "")
            if (value.startsWith("file://") && /\.(png|jpe?g|webp|gif|bmp|avif)(\?.*)?$/i.test(value))
                return value
        }
        return ""
    }
    readonly property bool hasAttachment: stackCount < 2 && attachmentImageUrl.length > 0 && attachmentPreview.status !== Image.Error
    readonly property string summary: entry?.summary || ""
    readonly property string body: plainBody(entry?.body || "")
    readonly property var timestamp: entry?.updated?.getTime() ? entry.updated : entry?.created
    readonly property var locale: Qt.locale(I18n.language)
    readonly property string formattedTime: !timestamp || isNaN(timestamp.getTime()) ? ""
        : timestamp.toDateString() === NotificationService.clock.date.toDateString()
            ? timestamp.toLocaleTimeString(locale, locale.timeFormat(Locale.ShortFormat))
            : timestamp.toLocaleString(locale, "d MMM, " + locale.timeFormat(Locale.ShortFormat))
    readonly property var notificationId: entry?.notificationId
    readonly property bool canReply: !!entry?.hasReplyAction && stackCount < 2
    // Without a default action a click raises the sender's window, as in Plasma.
    readonly property bool canRaiseApplication: {
        if (entry?.hasDefaultAction || stackCount > 1 || !entry?.desktopEntry) return false
        WindowCommands.senderRevision
        return !!WindowCommands.senderWindow(entry?.desktopEntry || "")?.valid
    }
    readonly property bool canOpen: !!entry?.hasDefaultAction || canRaiseApplication
    readonly property int invokeBehavior: entry?.resident ? KDE.Notifications.None : KDE.Notifications.Close
    readonly property bool expandable: expanded || title.truncated || message.truncated
    property bool expanded
    property var replyTarget: null

    implicitWidth: Theme.metrics.notificationCardWidth
    implicitHeight: Math.ceil(details.implicitHeight) + 22

    Component.onCompleted: restoreReply()
    onNotificationIdChanged: {
        resetInteraction()
        Qt.callLater(restoreReply)
    }
    onCanReplyChanged: {
        if (!canReply) cancelReply(!entry?.hasReplyAction)
        else Qt.callLater(restoreReply)
    }
    onVisibleChanged: {
        if (!visible) resetInteraction()
        else Qt.callLater(restoreReply)
    }

    function plainBody(markup: string): string {
        // The KDE BodyRole contains XML. Decode only after removing its tags
        // and pass the result to PlainText so images and links cannot load.
        const entities = { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'", nbsp: "\u00a0" }
        return markup.replace(/<[^>]*>|&(?:amp|lt|gt|quot|apos|nbsp|#[0-9]+|#x[0-9a-f]+);/gi, token => {
            if (token[0] === "<")
                return /^<(br\b|\/tr\b)/i.test(token) ? "\n" : /^<\/td\b/i.test(token) ? " " : ""
            if (token[1] !== "#")
                return entities[token.slice(1, -1).toLowerCase()] ?? token
            const code = token[2].toLowerCase() === "x"
                ? parseInt(token.slice(3, -1), 16) : parseInt(token.slice(2, -1), 10)
            return code > 0 && code <= 0x10ffff ? String.fromCodePoint(code) : ""
        }).trim()
    }

    function currentIndex() {
        return NotificationService.indexForNotification(feed, row, notificationId)
    }

    function resetInteraction() {
        expanded = false
        cancelReply(false)
    }

    function startReply() {
        const index = currentIndex()
        if (!canReply || !index || !feed.data(index, KDE.Notifications.HasReplyActionRole)) return
        restoreReply()
        replyTarget = replyRecipient(index)
        reply.focusField()
    }

    function replyRecipient(index) {
        const roles = KDE.Notifications
        return JSON.stringify([roles.IdRole, roles.CreatedRole, roles.DesktopEntryRole, roles.NotifyRcNameRole,
            roles.ApplicationNameRole, roles.OriginNameRole].map(role => feed.data(index, role)))
    }

    function stillAcceptsReply(index) {
        return index && feed.data(index, KDE.Notifications.HasReplyActionRole)
            && replyRecipient(index) === replyTarget
    }

    function restoreReply(): void {
        if (popup || !canReply || !visible || replyTarget) return
        const draft = NotificationService.replyDrafts.get(notificationId)
        const index = currentIndex()
        if (!draft || !index) return
        if (replyRecipient(index) !== draft.recipient) {
            NotificationService.discardReply(notificationId, draft.recipient)
            return
        }
        replyTarget = draft.recipient
        reply.text = draft.text
    }

    function cancelReply(discard = true) {
        if (discard && replyTarget)
            NotificationService.discardReply(notificationId, replyTarget)
        replyTarget = null
        reply?.clear()
    }

    function submitReply(draft: string) {
        const index = currentIndex()
        if (!replyTarget) return
        if (stillAcceptsReply(index))
            feed.reply(index, draft, invokeBehavior)
        cancelReply()
    }

    function activate() {
        if (stackCount > 1) {
            expandGroup()
        } else if (entry?.hasDefaultAction) {
            const index = currentIndex()
            if (index) {
                PopupFocus.forget()
                feed.window = card.Window.window
                feed.invokeDefaultAction(index, invokeBehavior)
            }
        } else if (!WindowCommands.activateApplication(entry?.desktopEntry || "") && expandable) {
            expanded = !expanded
        }
    }

    Connections {
        target: card.replying ? card.feed : null
        function onDataChanged(first, last, roles) {
            if (card.row < first.row || card.row > last.row) return
            const index = card.currentIndex()
            if (!card.stillAcceptsReply(index))
                card.cancelReply()
        }
    }
    Connections {
        target: card.replying ? KDE.Server : null
        function onNotificationRemoved(id) {
            if (id === card.notificationId) card.cancelReply()
        }
    }

    Connections {
        target: NotificationService
        function onCenterOpening() {
            const index = card.currentIndex()
            if (card.stillAcceptsReply(index))
                NotificationService.storeReply(card.notificationId, card.replyTarget, reply.text)
        }
    }

    HoverHandler { id: pointer }
    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: {
            sourceMenu.sourceMuted = NotificationService.isSourceMuted(card.sourceDesktopEntry, card.sourceNotifyRc)
            sourceMenu.popup()
        }
    }
    ShellMenu {
        id: sourceMenu
        property bool sourceMuted: false
        ShellMenuItem {
            visible: card.canConfigureSource
            height: visible ? implicitHeight : 0
            text: sourceMenu.sourceMuted
                ? I18n.strings.unmuteNotificationSource.arg(card.sourceName)
                : I18n.strings.muteNotificationSource.arg(card.sourceName)
            onTriggered: NotificationService.toggleSourceMuted(card.sourceDesktopEntry, card.sourceNotifyRc)
        }
        ShellMenuSeparator {
            visible: card.canConfigureSource
            height: visible ? implicitHeight : 0
        }
        ShellMenuItem {
            text: I18n.strings.notificationSettings
            onTriggered: {
                if (NotificationCenterState.activeCenter) NotificationCenterState.activeCenter.close()
                NotificationService.openNotificationSettings()
            }
        }
    }
    NotificationSurface {
        anchors.fill: parent
        popupOnly: !card.popup
        hovered: pointer.hovered
        keyboardFocus: activation.visualFocus
        critical: card.critical
    }

    Controls.AbstractButton {
        id: activation
        anchors.fill: parent
        enabled: card.stackCount > 1 || card.canOpen || card.expandable
        hoverEnabled: true
        Accessible.name: card.stackCount > 1 ? I18n.strings.showNotificationGroup.arg(card.stackCount)
            : card.canOpen ? (card.entry?.defaultActionLabel || I18n.strings.openNotification)
            : (card.expanded ? I18n.strings.showLess : I18n.strings.showMore)
        Accessible.description: card.summary || card.sourceName
        onClicked: card.activate()
        Keys.onReturnPressed: card.activate()
        Keys.onEnterPressed: card.activate()
        HoverHandler { cursorShape: activation.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
    }

    ColumnLayout {
        id: details
        anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 11; leftMargin: 10; rightMargin: 12 }
        spacing: 7
        clip: true

        RowLayout {
            Layout.fillWidth: true
            Layout.minimumHeight: 40
            spacing: 8

            Kirigami.Icon {
                Layout.alignment: card.expanded ? Qt.AlignTop : Qt.AlignVCenter
                Layout.minimumWidth: 40
                Layout.maximumWidth: 40
                Layout.preferredWidth: 40
                Layout.minimumHeight: 40
                Layout.maximumHeight: 40
                Layout.preferredHeight: 40
                source: card.entry?.image ?? card.sourceIcon
                fallback: card.sourceIcon
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    visible: card.showSource || card.critical
                    spacing: 6
                    Rectangle {
                        visible: card.critical
                        width: 7
                        height: 7
                        radius: height / 2
                        color: Theme.palette.system.red
                    }
                    ShellText {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: card.showSource
                            ? (card.entry?.originName ? card.sourceName + " · " + card.entry.originName : card.sourceName)
                            : I18n.strings.criticalNotification
                        color: card.critical ? Theme.palette.system.red : Theme.palette.text.secondaryLabel
                        font.weight: card.critical ? Theme.type.weight.semibold : Font.Normal
                        role: ShellText.Caption
                        elide: Text.ElideRight
                    }
                    ShellText {
                        visible: card.showSource && !!text
                        text: card.formattedTime
                        color: Theme.palette.text.secondaryLabel
                        role: ShellText.Caption
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    visible: !!title.text || (!card.showSource && !!card.formattedTime)
                    spacing: 8
                    ShellText {
                        id: title
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: card.summary
                        font.weight: Theme.type.weight.bold
                        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                        maximumLineCount: card.expanded ? 2147483647 : 1
                        elide: card.expanded ? Text.ElideNone : Text.ElideRight
                    }
                    ShellText {
                        visible: !card.showSource && !!text
                        text: card.formattedTime
                        color: Theme.palette.text.secondaryLabel
                        role: ShellText.Caption
                    }
                }
                ShellText {
                    id: message
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    visible: !!text
                    text: card.body
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                    maximumLineCount: card.expanded ? 2147483647 : 2
                    elide: card.expanded ? Text.ElideNone : Text.ElideRight
                }
            }
        }

        Rectangle {
            id: imageFrame
            Layout.fillWidth: true
            Layout.leftMargin: 48
            Layout.preferredHeight: visible ? 140 : 0
            visible: card.hasAttachment
            radius: Theme.radius.field
            color: Theme.palette.surface.secondary
            border.color: Theme.palette.state.border
            clip: true

            Image {
                id: attachmentPreview
                anchors.fill: parent
                anchors.margins: 2
                source: card.attachmentImageUrl
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
            }
        }

        Flow {
            id: buttons
            readonly property real maxButtonWidth: Math.max(1, details.width - 48)
            Layout.fillWidth: true
            Layout.leftMargin: 48
            Layout.preferredHeight: visible ? Math.ceil(implicitHeight) : 0
            visible: (card.stackCount > 1 || card.expandable || card.canReply || actions.count > 0) && !card.replying
            spacing: 4
            layoutDirection: Qt.RightToLeft
            Repeater {
                id: actions
                model: card.stackCount < 2 ? card.entry?.actionLabels : null
                CapsuleButton {
                    required property string modelData
                    required property int index
                    width: Math.min(implicitWidth, buttons.maxButtonWidth)
                    text: modelData
                    onClicked: {
                        const row = card.currentIndex()
                        const name = card.entry?.actionNames?.[index]
                        if (row && name) {
                            PopupFocus.forget()
                            card.feed.window = card.Window.window
                            card.feed.invokeAction(row, name, card.invokeBehavior)
                        }
                    }
                }
            }
            CapsuleButton {
                visible: card.canReply
                width: Math.min(implicitWidth, buttons.maxButtonWidth)
                text: card.entry?.replyActionLabel || I18n.strings.replyNotification
                onClicked: card.startReply()
            }
            CapsuleButton {
                visible: card.stackCount > 1 || card.expandable
                width: Math.min(implicitWidth, buttons.maxButtonWidth)
                text: card.stackCount > 1 ? I18n.strings.showNotificationGroup.arg(card.stackCount)
                    : card.expanded ? I18n.strings.showLess : I18n.strings.showMore
                onClicked: {
                    if (card.stackCount > 1) card.expandGroup()
                    else card.expanded = !card.expanded
                }
            }
        }

        NotificationReply {
            id: reply
            Layout.fillWidth: true
            visible: card.replying
            placeholderText: card.entry?.replyPlaceholderText || I18n.strings.replyNotificationPlaceholder
            submitText: card.entry?.replySubmitButtonText || I18n.strings.sendNotificationReply
            submitMaxWidth: card.width / 3
            onSubmitted: text => card.submitReply(text)
            onEdited: text => {
                if (!card.popup && card.stillAcceptsReply(card.currentIndex()))
                    NotificationService.storeReply(card.notificationId, card.replyTarget, text)
            }
            onCancelled: {
                card.cancelReply()
                card.forceActiveFocus(Qt.ShortcutFocusReason)
            }
        }
    }

    CapsuleButton {
        id: dismiss
        x: -3
        y: -3
        implicitHeight: 20
        round: true
        symbol: "close"
        visible: !!card.entry?.closable
        opacity: card.hovered || card.activeFocus || visualFocus ? 1 : 0
        enabled: opacity > 0
        Accessible.name: card.popup ? I18n.strings.dismissNotification : I18n.strings.clearNotification
        onClicked: {
            const index = card.currentIndex()
            if (!index) return
            card.cancelReply()
            if (card.popup) NotificationService.dismissPopup(index)
            else card.feed.close(index)
        }
    }
}
