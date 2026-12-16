import QtQuick
import qs.design
import qs.i18n
import qs.services

PopoverButton {
    id: button
    symbol: AudioService.volumeIcon
    text: AudioService.audio ? I18n.strings.volumeLevel.arg(AudioService.volume) : I18n.strings.volume
    popover: SoundPopover {}

    WheelHandler {
        enabled: !!AudioService.audio
        onWheel: event => {
            if (event.angleDelta.y !== 0) {
                AudioService.adjustVolume(5 * event.angleDelta.y / 120)
                event.accepted = true
            }
        }
    }
}
