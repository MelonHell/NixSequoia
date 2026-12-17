import QtQuick
import QtQuick.Layouts
import qs.design
import qs.i18n
import qs.services

ColumnLayout {
    id: page
    signal dismissRequested()
    spacing: 6

    readonly property var locale: Qt.locale(I18n.language)
    readonly property string untilLabel: {
        if (!NotificationService.quiet) return ""
        if (NotificationService.quietMode === "indefinite") return I18n.strings.quietUntilOff
        const until = NotificationService.quietUntil
        if (!until || isNaN(until.getTime())) return I18n.strings.onState
        return I18n.strings.quietUntilTime.arg(until.toLocaleTimeString(locale, locale.timeFormat(Locale.ShortFormat)))
    }

    ShellToggleRow {
        Layout.fillWidth: true
        label: I18n.strings.focusMode
        checked: NotificationService.quiet
        onToggled: checked => {
            if (checked) NotificationService.setQuietIndefinite()
            else NotificationService.setQuietOff()
        }
    }

    ShellStatusText {
        visible: !!page.untilLabel
        text: page.untilLabel
    }

    ShellSeparator { Layout.fillWidth: true }

    ShellMenuItem {
        Layout.fillWidth: true
        text: I18n.strings.quietUntilOff
        standalone: true
        checkable: true
        checked: NotificationService.quiet && NotificationService.quietMode === "indefinite"
        onTriggered: NotificationService.setQuietIndefinite()
    }

    ShellMenuItem {
        Layout.fillWidth: true
        text: I18n.strings.quietHour
        standalone: true
        onTriggered: NotificationService.setQuietForHours(1)
    }

    ShellMenuItem {
        Layout.fillWidth: true
        text: I18n.strings.quietUntilTomorrow
        standalone: true
        onTriggered: NotificationService.setQuietUntilTomorrow()
    }

    ShellSeparator { Layout.fillWidth: true }

    ShellMenuItem {
        Layout.fillWidth: true
        text: I18n.strings.notificationSettings
        standalone: true
        onTriggered: {
            page.dismissRequested()
            NotificationService.openNotificationSettings()
        }
    }
}
