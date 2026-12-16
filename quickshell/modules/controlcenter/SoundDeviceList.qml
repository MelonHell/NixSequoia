import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs.design
import qs.i18n
import qs.services

ColumnLayout {
    id: devices
    property bool input: false
    readonly property list<PwNode> nodes: input ? AudioService.soundInputs : AudioService.soundOutputs
    readonly property PwNode activeNode: input ? AudioService.source : AudioService.sink
    spacing: 5

    ShellText {
        text: devices.input ? I18n.strings.soundInput : I18n.strings.soundOutput
        role: ShellText.Section
    }
    ShellText {
        visible: devices.nodes.length === 0
        text: devices.input ? I18n.strings.noSoundInput : I18n.strings.noSoundOutput
        color: Theme.palette.text.secondaryLabel
    }
    Repeater {
        model: devices.nodes
        ShellItemDelegate {
            id: device
            required property PwNode modelData
            readonly property bool current: modelData === devices.activeNode
            Layout.fillWidth: true
            leftPadding: 22
            rightPadding: 5
            verticalPadding: 3
            text: AudioService.soundDeviceName(modelData)
            marked: current
            Accessible.role: Accessible.RadioButton
            Accessible.name: text
            Accessible.checkable: true
            Accessible.checked: current
            onClicked: {
                if (devices.input) AudioService.selectSoundInput(modelData)
                else AudioService.selectSoundOutput(modelData)
            }
            contentItem: Text {
                text: device.text
                textFormat: Text.PlainText
                font: device.font
                wrapMode: Text.Wrap
                color: Theme.palette.text.label
            }
        }
    }
}
