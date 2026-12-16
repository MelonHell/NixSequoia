import QtQuick
import QtQuick.Layouts
import qs.design
import qs.i18n
import qs.modules.controlcenter
import qs.services

StatusPopover {
    id: sound
    preferredWidth: 288

    contentItem: ColumnLayout {
        spacing: 5

        VolumeControl { Layout.fillWidth: true }
        ShellSeparator {
            Layout.fillWidth: true
            Layout.topMargin: 3
        }
        SoundDeviceList { Layout.fillWidth: true }
        ShellMenuItem {
            Layout.fillWidth: true
            text: I18n.strings.soundSettings
            standalone: true
            onTriggered: {
                sound.close()
                SystemStatus.settings("kcm_pulseaudio")
            }
        }
    }
}
