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
    spacing: 4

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
        ShellActionRow {
            id: device
            required property PwNode modelData
            readonly property bool current: modelData === devices.activeNode
            text: AudioService.soundDeviceName(modelData)
            selected: current
            leadingSymbol: devices.input ? "microphone" : "volumeHigh"
            leadingActive: current
            Accessible.role: Accessible.RadioButton
            Accessible.checkable: true
            Accessible.checked: current
            onClicked: {
                if (devices.input) AudioService.selectSoundInput(modelData)
                else AudioService.selectSoundOutput(modelData)
            }
        }
    }
}
