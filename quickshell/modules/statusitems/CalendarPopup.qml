import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import qs.design
import qs.i18n
import qs.services

StatusPopover {
    id: calendar
    preferredWidth: 248
    closeOnOpener: false
    property int wallClockRevision: 0
    readonly property date today: {
        wallClockRevision
        return SystemStatus.clock.date
    }
    Connections {
        target: SystemState
        function onWallClockChanged() {
            calendar.wallClockRevision++
            if (calendar.visible) calendar.page = new Date()
        }
    }
    readonly property var language: Qt.locale(I18n.language)
    property date page: today
    property date selectedDate: today
    function sameDay(a: date, b: date): bool {
        return a.getFullYear() === b.getFullYear()
            && a.getMonth() === b.getMonth()
            && a.getDate() === b.getDate()
    }
    readonly property bool isViewingToday: page.getFullYear() === today.getFullYear()
        && page.getMonth() === today.getMonth() && sameDay(selectedDate, today)
    function shift(months) { page = new Date(page.getFullYear(), page.getMonth() + months, 1) }
    function jumpToToday() {
        page = today
        selectedDate = today
    }
    readonly property string monthTitle: {
        const name = language.standaloneMonthName(page.getMonth(), Locale.LongFormat)
        return name.charAt(0).toUpperCase() + name.slice(1) + " " + page.getFullYear()
    }
    readonly property string selectedDateLabel: {
        const raw = language.toString(selectedDate, "ddd, d MMMM yyyy")
        return raw.charAt(0).toUpperCase() + raw.slice(1)
    }
    onAboutToShow: jumpToToday()

    component NavigationButton: ShellToolButton {
        implicitWidth: 40
        implicitHeight: 40
    }

    contentItem: ColumnLayout {
        spacing: 2
        RowLayout {
            NavigationButton { symbol: "chevronLeft"; Accessible.name: I18n.strings.previousMonth; onClicked: calendar.shift(-1) }
            NavigationButton {
                Layout.fillWidth: true
                text: calendar.monthTitle
                Accessible.name: text + ", " + I18n.strings.today
                onClicked: calendar.jumpToToday()
            }
            NavigationButton { symbol: "chevronRight"; Accessible.name: I18n.strings.nextMonth; onClicked: calendar.shift(1) }
        }
        Controls.DayOfWeekRow {
            Layout.fillWidth: true
            locale: calendar.language
            font.pixelSize: Theme.type.caption
        }
        Controls.MonthGrid {
            Layout.fillWidth: true
            Layout.preferredHeight: 162
            locale: calendar.language
            month: calendar.page.getMonth()
            year: calendar.page.getFullYear()
            delegate: Rectangle {
                id: dayCell
                required property var model
                readonly property bool selected: calendar.sameDay(model.date, calendar.selectedDate)
                radius: Theme.radius.row
                color: model.today ? Theme.palette.control.accentFill
                    : selected ? Theme.palette.selection.inactiveBackground
                    : dayHover.hovered ? Theme.palette.state.hover : "transparent"
                border.width: selected && !model.today ? 1 : 0
                border.color: Theme.palette.control.accent
                ShellText {
                    anchors.centerIn: parent
                    text: model.day
                    color: model.today ? Theme.palette.selection.foreground
                        : model.month === calendar.page.getMonth() ? Theme.palette.text.label : Theme.palette.text.secondaryLabel
                }
                HoverHandler { id: dayHover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: {
                        calendar.selectedDate = model.date
                        if (model.month !== calendar.page.getMonth() || model.year !== calendar.page.getFullYear())
                            calendar.page = new Date(model.year, model.month, 1)
                    }
                }
            }
        }
        ShellSeparator { Layout.fillWidth: true; Layout.topMargin: Theme.space.xs }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Theme.space.xxs
            spacing: Theme.space.xs
            ShellText {
                Layout.fillWidth: true
                text: calendar.selectedDateLabel
                role: ShellText.Caption
                color: Theme.palette.text.secondaryLabel
                elide: Text.ElideRight
            }
            CapsuleButton {
                visible: !calendar.isViewingToday
                text: I18n.strings.today
                onClicked: calendar.jumpToToday()
            }
        }
    }
}
