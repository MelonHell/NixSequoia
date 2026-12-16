import QtQuick
import Quickshell
import qs.design
import qs.i18n
import qs.modules.notifications as Notifications
import qs.services

PopoverButton {
    id: clockButton
    required property ShellScreen targetScreen
    autoToggle: false
    signal popupClosedByPointer()
    readonly property var language: Qt.locale(I18n.language)
    text: language.toString(SystemStatus.clock.date, "ddd d MMM") + "  "
        + language.toString(SystemStatus.clock.date, language.timeFormat(Locale.ShortFormat))
    Accessible.name: text + ", " + I18n.strings.notificationCenter
    Accessible.description: I18n.strings.clockCalendarHint
    selected: notificationCenter.visible || calendar.visible
    function toggleNotifications(fromPointer = false) {
        if (notificationCenter.visible) {
            notificationCenter.close()
            if (fromPointer) popupClosedByPointer()
        } else {
            calendar.close()
            notificationCenter.open()
        }
    }
    function toggleCalendar(fromPointer = false) {
        if (calendar.visible) {
            calendar.close()
            if (fromPointer) popupClosedByPointer()
        } else {
            notificationCenter.close()
            calendar.open()
        }
    }
    onClicked: toggleNotifications()
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier))) {
            toggleCalendar()
            event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            toggleNotifications()
            event.accepted = true
        }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton | (notificationCenter.visible ? Qt.LeftButton : Qt.NoButton)
        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) clockButton.toggleCalendar(mouse.source === Qt.MouseEventNotSynthesized)
        }
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) clockButton.toggleNotifications(mouse.source === Qt.MouseEventNotSynthesized)
        }
    }
    Notifications.NotificationCenter {
        id: notificationCenter
        anchorItem: clockButton.anchor
        targetScreen: clockButton.targetScreen
    }
    popover: CalendarPopup { id: calendar }
}
