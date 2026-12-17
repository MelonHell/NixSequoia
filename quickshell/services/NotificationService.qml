pragma Singleton
import QtQuick
import Quickshell
import org.kde.notificationmanager as Notifications

Singleton {
    id: service

    // The banners' cards keep a reply being typed before the center takes their place.
    signal centerOpening()
    // Cards read it so that "today" turns into a date after midnight.
    readonly property SystemClock clock: SystemClock { precision: SystemClock.Minutes }
    readonly property alias quiet: inhibition.quiet
    readonly property alias quietMode: inhibition.mode
    readonly property alias quietUntil: inhibition.until
    // Do-not-disturb from any source: manual shell setting, an application, a fullscreen window or mirrored screens.
    readonly property bool dnd: quiet || settings.notificationsInhibitedByApplication
        || (settings.inhibitNotificationsWhenFullscreen && settings.fullscreenFocused)
        || (settings.inhibitNotificationsWhenScreensMirrored && settings.screensMirrored)
    // The open center covers the banners' place, so they stay hidden while it is shown.
    readonly property bool inhibited: dnd || NotificationCenterState.open
    readonly property var bannerIds: selection.ids
    readonly property bool overlayBanners: selection.overlay
    readonly property var replyDrafts: new Map()
    readonly property var soundHandled: new Set()

    readonly property Notifications.Settings settings: Notifications.Settings {
        onSettingsChanged: {
            service.refreshInhibition()
            Qt.callLater(service.updateBanners)
        }
    }
    readonly property Notifications.Notifications history: Notifications.Notifications {
        showNotifications: true
        showJobs: false
        showExpired: true
        showDismissed: false
        showAddedDuringInhibition: true
        ignoreBlacklistDuringInhibition: false
        groupMode: Notifications.Notifications.GroupApplicationsFlat
        groupLimit: 1
        expandUnread: false
        sortMode: Notifications.Notifications.SortByDate
        sortOrder: Qt.DescendingOrder
        blacklistedDesktopEntries: service.settings.historyBlacklistedApplications
        blacklistedNotifyRcNames: service.settings.historyBlacklistedServices
    }
    readonly property Notifications.Notifications popups: Notifications.Notifications {
        showNotifications: true
        showJobs: false
        blacklistedDesktopEntries: service.settings.popupBlacklistedApplications
        blacklistedNotifyRcNames: service.settings.popupBlacklistedServices

        sortMode: Notifications.Notifications.SortByTypeAndUrgency
        sortOrder: Qt.AscendingOrder
        showAddedDuringInhibition: true
        ignoreBlacklistDuringInhibition: false

        onRowsInserted: Qt.callLater(service.updateBanners)
        onRowsRemoved: Qt.callLater(service.updateBanners)
        onRowsMoved: Qt.callLater(service.updateBanners)
        onModelReset: Qt.callLater(service.updateBanners)
        onLayoutChanged: Qt.callLater(service.updateBanners)
        onDataChanged: Qt.callLater(service.updateBanners)
    }

    QtObject {
        id: inhibition
        property bool quiet: false
        property string mode: ""
        property var until: null
    }

    QtObject {
        id: selection
        property var ids: []
        property bool overlay: false
    }

    Timer {
        id: deadline
        onTriggered: service.refreshInhibition()
    }

    Connections {
        target: SystemState
        function onWallClockChanged() { service.refreshInhibition() }
    }

    Connections {
        target: Notifications.Server
        function onValidChanged() { service.syncServer() }
        function onNotificationRemoved(id) {
            service.soundHandled.delete(id)
            service.replyDrafts.delete(id)
        }
    }
    Component.onCompleted: {
        refreshInhibition()
        syncServer()
        updateBanners()
    }
    onInhibitedChanged: syncServer()
    onDndChanged: {
        // Sweep suppressed rows while the previous policy is still known, so
        // allowed critical notifications remain queued when DND ends.
        updateBanners(!dnd)
    }

    function openCenter(center): void {
        centerOpening()
        NotificationCenterState.activeCenter = center
    }

    Connections {
        target: NotificationCenterState
        function onOpenChanged() { service.updateBanners(false, !NotificationCenterState.open) }
    }

    // KDE keeps expired notifications in its cache. Mark expired transient rows
    // dismissed so the history filters them before grouping, without a second close.
    Notifications.Notifications {
        id: transientNotifications
        showNotifications: true
        showJobs: false
        showExpired: true
        showDismissed: false
        filterRole: Notifications.Notifications.TransientRole
        filterRegularExpression: /^true$/
        onRowsInserted: Qt.callLater(service.hideExpiredTransient)
        onDataChanged: (first, last, roles) => {
            if (roles.length === 0 || roles.includes(Notifications.Notifications.ExpiredRole))
                Qt.callLater(service.hideExpiredTransient)
        }
    }

    function refreshInhibition() {
        if (!settings || !inhibition)
            return

        const untilDate = settings.notificationsInhibitedUntil
        const untilMs = untilDate?.getTime() ?? 0
        const remaining = untilMs - Date.now()
        const manual = remaining > 0
        deadline.stop()
        if (manual) {
            deadline.interval = Math.min(Math.ceil(remaining), 2147483647)
            deadline.start()
            inhibition.until = untilDate
            inhibition.mode = remaining > 30 * 24 * 60 * 60 * 1000 ? "indefinite" : "timed"
        } else {
            inhibition.until = null
            inhibition.mode = ""
        }
        inhibition.quiet = manual
    }

    function syncServer(): void {
        if (Notifications.Server.valid) {
            Notifications.Server.inhibited = inhibited
        } else {
            soundHandled.clear()
            replyDrafts.clear()
        }
    }

    function bannerAllowed(index, urgency, inDnd): bool {
        const roles = Notifications.Notifications
        if (popups.data(index, roles.UserActionFeedbackRole)) return true
        if (!inDnd) return urgency !== roles.LowUrgency || settings.lowPriorityPopups
        return (urgency === roles.CriticalUrgency && settings.criticalPopupsInDoNotDisturbMode)
            || settings.doNotDisturbPopupWhitelistedApplications.includes(popups.data(index, roles.DesktopEntryRole)
                || (popups.data(index, roles.ConfigurableRole) ? "" : "@other"))
            || settings.doNotDisturbPopupWhitelistedServices.includes(popups.data(index, roles.NotifyRcNameRole))
    }

    function updateBanners(leavingDnd, closingCenter): void {
        if (!popups || !selection) return
        const isLeavingDnd = Boolean(leavingDnd)
        const isClosingCenter = Boolean(closingCenter)
        const roles = Notifications.Notifications
        const ids = []
        const expire = []
        let overlay = false
        for (let row = 0; row < popups.rowCount(); row++) {
            const index = popups.index(row, 0)
            const urgency = popups.data(index, roles.UrgencyRole)
            const wasInhibited = popups.data(index, roles.WasAddedDuringInhibitionRole)
            if (NotificationCenterState.open || (isClosingCenter && wasInhibited)
                || !bannerAllowed(index, urgency, dnd || (isLeavingDnd && wasInhibited))) {
                expire.push(row)
            } else if (ids.length < 3) {
                ids.push(popups.data(index, roles.IdRole))
                overlay = overlay || urgency === roles.CriticalUrgency
                    || (urgency === roles.NormalUrgency && !settings.inhibitNotificationsWhenFullscreen)
            }
        }
        if (ids.length !== selection.ids.length || ids.some((id, index) => id !== selection.ids[index]))
            selection.ids = ids
        selection.overlay = overlay
        for (const row of expire.reverse())
            expirePopup(popups.index(row, 0))
    }

    function setQuietUntil(date) {
        settings.notificationsInhibitedUntil = date
        settings.save()
        refreshInhibition()
    }

    function setQuietOff() {
        setQuietUntil(undefined)
    }

    function setQuietIndefinite() {
        setQuietUntil(new Date(Date.now() + 365 * 24 * 60 * 60 * 1000))
    }

    function setQuietForHours(hours: real) {
        setQuietUntil(new Date(Date.now() + Math.max(1, hours) * 60 * 60 * 1000))
    }

    function setQuietUntilTomorrow() {
        const now = new Date()
        const target = new Date(now.getFullYear(), now.getMonth(), now.getDate(), 7, 0, 0, 0)
        if (target.getTime() <= now.getTime())
            target.setDate(target.getDate() + 1)
        setQuietUntil(target)
    }

    function toggleQuiet() {
        if (quiet) setQuietOff()
        else setQuietIndefinite()
    }

    function canConfigureSource(desktopEntry, notifyRcName): bool {
        return Boolean(desktopEntry || notifyRcName)
    }

    function isSourceMuted(desktopEntry, notifyRcName): bool {
        if (desktopEntry)
            return !(settings.applicationBehavior(desktopEntry) & Notifications.Settings.ShowPopups)
        if (notifyRcName)
            return !(settings.serviceBehavior(notifyRcName) & Notifications.Settings.ShowPopups)
        return false
    }

    function toggleSourceMuted(desktopEntry, notifyRcName): void {
        if (desktopEntry) {
            const current = settings.applicationBehavior(desktopEntry)
            const next = (current & Notifications.Settings.ShowPopups)
                ? (current & ~Notifications.Settings.ShowPopups)
                : (current | Notifications.Settings.ShowPopups)
            settings.setApplicationBehavior(desktopEntry, next)
            settings.save()
        } else if (notifyRcName) {
            const current = settings.serviceBehavior(notifyRcName)
            const next = (current & Notifications.Settings.ShowPopups)
                ? (current & ~Notifications.Settings.ShowPopups)
                : (current | Notifications.Settings.ShowPopups)
            settings.setServiceBehavior(notifyRcName, next)
            settings.save()
        }
    }

    function openNotificationSettings(): void {
        SystemStatus.settings("kcm_notifications")
    }

    function indexForNotification(feed: Notifications.Notifications, row: int, notificationId: var): var {
        if (notificationId === undefined || notificationId === null) return null
        const index = feed.index(row, 0)
        return index.valid && feed.data(index, Notifications.Notifications.IdRole) === notificationId ? index : null
    }

    function dismissPopup(index: var) {
        retirePopup(index, true)
    }

    function expirePopup(index: var) {
        retirePopup(index, false)
    }

    function retirePopup(index: var, closeTransient: bool) {
        if (!index?.valid) return

        // Retain live actions the same way Plasma does when a banner times out.
        const roles = Notifications.Notifications
        const keepActions = popups.data(index, roles.ResidentRole) || popups.data(index, roles.HasDefaultActionRole)
            || popups.data(index, roles.HasReplyActionRole) || (popups.data(index, roles.ActionNamesRole)?.length ?? 0) > 0
        if (!closeTransient && replyDrafts.has(popups.data(index, roles.IdRole))) {
            popups.stopTimeout(index)
            popups.setData(index, true, roles.ExpiredRole)
        } else if (popups.data(index, roles.TransientRole)) {
            if (closeTransient)
                popups.close(index)
            else
                popups.expire(index)
        } else if (keepActions) {
            popups.stopTimeout(index)
            popups.setData(index, true, roles.ExpiredRole)
        } else {
            popups.expire(index)
        }
    }

    function playSound(index, notificationId): void {
        if (!index?.valid || soundHandled.has(notificationId)) return
        soundHandled.add(notificationId)
        if (!dnd && !NotificationCenterState.open)
            popups.playSoundHint(index)
    }

    function storeReply(id, recipient, text): void {
        if (recipient && text)
            replyDrafts.set(id, { recipient, text })
        else
            discardReply(id, recipient)
    }

    function discardReply(id, recipient): void {
        if (replyDrafts.get(id)?.recipient !== recipient) return
        replyDrafts.delete(id)
        Qt.callLater(hideExpiredTransient)
    }

    function hideExpiredTransient() {
        for (let row = transientNotifications.rowCount() - 1; row >= 0; row--) {
            const index = transientNotifications.index(row, 0)
            if (transientNotifications.data(index, Notifications.Notifications.ExpiredRole)
                && !replyDrafts.has(transientNotifications.data(index, Notifications.Notifications.IdRole)))
                transientNotifications.setData(index, true, Notifications.Notifications.DismissedRole)
        }
    }

    function clearHistory() {
        for (let row = history.rowCount() - 1; row >= 0; row--) {
            const index = history.index(row, 0)
            if (!history.data(index, Notifications.Notifications.IsInGroupRole))
                history.close(index)
        }
    }
}
