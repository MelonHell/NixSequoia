import QtQuick
import QtQuick.Layouts
import qs.design
import qs.i18n
import qs.services

PopoverButton {
    id: button

    text: I18n.strings.fileOperations
    symbol: "fileOperations"
    visible: FileOperations.jobs.activeJobsCount > 0 || selected

    popover: StatusPopover {
        id: popup
        scrollable: true
        preferredWidth: 320
        bodySpacing: 10

        ShellText {
            Layout.fillWidth: true
            text: I18n.strings.fileOperations
            role: ShellText.Section
        }
        ShellText {
            Layout.fillWidth: true
            visible: FileOperations.jobs.activeJobsCount === 0
            text: I18n.strings.noFileOperations
            color: Theme.palette.text.secondaryLabel
            wrapMode: Text.Wrap
        }

        Repeater {
            model: popup.visible ? FileOperations.jobs : null

            FileOperationRow {
                Layout.fillWidth: true
            }
        }
    }
}
