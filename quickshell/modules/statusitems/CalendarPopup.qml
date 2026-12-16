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
    function shift(months) { page = new Date(page.getFullYear(), page.getMonth() + months, 1) }
    readonly property string monthTitle: {
        const name = language.standaloneMonthName(page.getMonth(), Locale.LongFormat)
        return name.charAt(0).toUpperCase() + name.slice(1) + " " + page.getFullYear()
    }
    onAboutToShow: page = today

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
                onClicked: calendar.page = calendar.today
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
                required property var model
                radius: Theme.radius.row
                color: model.today ? Theme.palette.control.accentFill : "transparent"
                ShellText {
                    anchors.centerIn: parent
                    text: model.day
                    color: model.today ? Theme.palette.selection.foreground
                        : model.month === calendar.page.getMonth() ? Theme.palette.text.label : Theme.palette.text.secondaryLabel
                }
            }
        }
    }
}
