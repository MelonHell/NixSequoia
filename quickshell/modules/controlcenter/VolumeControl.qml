import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs.design
import qs.i18n
import qs.services

RowLayout {
    id: control
    property bool input: false
    readonly property PwNodeAudio audio: input ? AudioService.inputAudio : AudioService.audio
    readonly property int percent: input ? AudioService.inputVolume : AudioService.volume
    readonly property string label: input ? I18n.strings.inputVolume : I18n.strings.volume
    enabled: !!audio
    spacing: 8

    LevelSlider {
        Layout.fillWidth: true
        title: enabled ? (control.input ? I18n.strings.inputVolumeLevel : I18n.strings.volumeLevel).arg(control.percent) : control.label
        symbol: control.input ? (control.audio?.muted ? "microphoneMuted" : "microphone") : AudioService.volumeIcon
        accessibleName: control.label
        maximum: 100
        stepSize: 1
        value: control.percent
        onMoved: value => {
            if (control.input) AudioService.setInputVolume(value)
            else AudioService.setVolume(value)
        }
    }
    ShellToolButton {
        id: muteButton
        Layout.alignment: Qt.AlignBottom
        implicitWidth: 22
        implicitHeight: 21
        symbol: control.input ? (control.audio?.muted ? "microphoneMuted" : "microphone") : AudioService.volumeIcon
        Accessible.name: control.input
            ? (control.audio?.muted ? I18n.strings.unmuteMicrophone : I18n.strings.muteMicrophone)
            : (control.audio?.muted ? I18n.strings.unmute : I18n.strings.mute)
        onClicked: {
            if (control.input) AudioService.toggleInputMute()
            else AudioService.toggleMute()
        }
    }
}
