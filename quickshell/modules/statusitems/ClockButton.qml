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
    property int wallClockRevision: 0
    readonly property date currentTime: {
        wallClockRevision
        return SystemStatus.clock.date
    }
    readonly property var language: Qt.locale(I18n.language)
    text: language.toString(currentTime, "ddd d MMM") + "  "
        + language.toString(currentTime, language.timeFormat(Locale.ShortFormat))
    Accessible.name: text + ", " + (NotificationService.dnd ? I18n.strings.focusMode + ", " : "") + I18n.strings.notificationCenter
    Accessible.description: I18n.strings.clockCalendarHint
    selected: notificationCenter.visible || calendar.visible
    contentItem: Item {
        implicitWidth: (NotificationService.dnd ? dndSymbol.width + Theme.space.xs : 0) + clockLabel.implicitWidth
        StatusSymbol {
            id: dndSymbol
            visible: NotificationService.dnd
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            symbol: "moon"
            scale: 0.78
            opacity: 0.78
        }
        Text {
            id: clockLabel
            x: NotificationService.dnd ? dndSymbol.width + Theme.space.xs : 0
            y: Theme.menuBarBaseline - baselineOffset
            text: clockButton.text
            textFormat: Text.PlainText
            font: clockButton.font
            color: Theme.palette.text.label
            opacity: NotificationService.dnd ? 0.72 : 1
        }
    }
    Connections {
        target: SystemState
        function onWallClockChanged() { clockButton.wallClockRevision++ }
    }
    function toggleNotifications(fromPointer = false) {
        if (notificationCenter.visible) {
            notificationCenter.close()
            if (fromPointer) popupClosedByPointer()
        } else if (calendar.visible) {
            calendar.close()
            Qt.callLater(() => { if (!calendar.visible) notificationCenter.open() })
        } else {
            notificationCenter.open()
        }
    }
    function toggleCalendar(fromPointer = false) {
        if (calendar.visible) {
            calendar.close()
            if (fromPointer) popupClosedByPointer()
        } else if (notificationCenter.visible) {
            notificationCenter.close()
            Qt.callLater(() => { if (!notificationCenter.visible) calendar.open() })
        } else {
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
        acceptedButtons: Qt.RightButton | Qt.MiddleButton | (notificationCenter.visible || calendar.visible ? Qt.LeftButton : Qt.NoButton)
        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) clockButton.toggleCalendar(mouse.source === Qt.MouseEventNotSynthesized)
            else if (mouse.button === Qt.MiddleButton) NotificationService.toggleQuiet()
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
