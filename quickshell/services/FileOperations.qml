pragma Singleton
import QtQuick
import Quickshell
import org.kde.notificationmanager as Notifications

Singleton {
    // Read jobDetails through a delegate. Calling data() for that role can
    // transfer ownership of KDE's Job object to an engine that is reloading.
    readonly property Notifications.Notifications jobs: Notifications.Notifications {
        showNotifications: false
        showJobs: true
        showDismissed: true
        showAddedDuringInhibition: true
        groupMode: Notifications.Notifications.GroupDisabled
        filterRole: Notifications.Notifications.JobStateRole
        filterRegularExpression: new RegExp("^(" + Notifications.Notifications.JobStateRunning
            + "|" + Notifications.Notifications.JobStateSuspended + ")$")
    }
}
