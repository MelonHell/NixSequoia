import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.design
import qs.i18n
import qs.services

PopoverButton {
    id: button

    readonly property var disconnectedOperations: Object.entries(RemovableDevices.operations)
        .filter(([id]) => !RemovableDevices.drives.some(drive => drive.id === Number(id)))
        .map(([, operation]) => operation)

    text: I18n.strings.removableDevices
    imageSource: Quickshell.iconPath("media-eject")
    visible: RemovableDevices.drives.length > 0 || selected
        || disconnectedOperations.length > 0 || RemovableDevices.feedback.length > 0

    function resultText(feedback) {
        switch (feedback.status) {
        case "removed": return I18n.strings.deviceRemoved
        case "unmounted": return I18n.strings.deviceUnmounted
        case "opened": return I18n.strings.deviceOpened
        case "busy": return I18n.strings.deviceBusy
        case "changed": return I18n.strings.deviceChanged
        default: return feedback.operation === "open" ? I18n.strings.deviceOpenFailed : I18n.strings.deviceRemoveFailed
        }
    }

    popover: StatusPopover {
        scrollable: true
        preferredWidth: 310
        bodySpacing: 6

        ShellText {
            Layout.fillWidth: true
            visible: RemovableDevices.drives.length === 0 && RemovableDevices.feedback.length === 0
                && button.disconnectedOperations.length === 0
            text: I18n.strings.noRemovableDevices
            wrapMode: Text.Wrap
        }

        Repeater {
            model: RemovableDevices.drives

            ColumnLayout {
                id: drive
                required property var modelData
                readonly property var operation: RemovableDevices.operations[modelData.id]
                Layout.fillWidth: true
                spacing: 3

                ShellText {
                    Layout.fillWidth: true
                    text: drive.modelData.label
                    role: ShellText.Section
                    elide: Text.ElideRight
                }

                Repeater {
                    model: drive.modelData.volumes
                    ShellMenuItem {
                        required property var modelData
                        Layout.fillWidth: true
                        implicitWidth: 120
                        enabled: !drive.operation
                        text: I18n.strings.openDeviceInFileManager.arg(modelData.label)
                        standalone: true
                        onTriggered: RemovableDevices.request("open", drive.modelData, modelData)
                    }
                }

                ShellMenuItem {
                    Layout.fillWidth: true
                    enabled: !drive.operation
                    text: I18n.strings.removeDevice
                    standalone: true
                    onTriggered: RemovableDevices.request("remove", drive.modelData)
                }

                ShellText {
                    Layout.fillWidth: true
                    visible: !!drive.operation
                    text: drive.operation?.operation === "open"
                        ? I18n.strings.deviceOpening : I18n.strings.deviceRemoving
                    wrapMode: Text.Wrap
                }
            }
        }

        Repeater {
            model: button.disconnectedOperations
            ShellText {
                required property var modelData
                Layout.fillWidth: true
                text: modelData.label + "\n" + (modelData.operation === "open"
                    ? I18n.strings.deviceOpening : I18n.strings.deviceRemoving)
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
            }
        }

        Repeater {
            model: ScriptModel { values: RemovableDevices.feedback; objectProp: "feedbackId" }

            ShellText {
                required property var modelData
                Layout.fillWidth: true
                text: modelData.label + "\n" + button.resultText(modelData)
                    + (modelData.detail ? "\n" + modelData.detail : "")
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
            }
        }
    }
}
