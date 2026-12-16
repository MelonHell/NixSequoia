import QtQuick
import QtQuick.Layouts
import qs.design

ColumnLayout {
    spacing: 8

    SoundDeviceList { Layout.fillWidth: true }
    VolumeControl { Layout.fillWidth: true }

    ShellSeparator { Layout.fillWidth: true }

    SoundDeviceList {
        Layout.fillWidth: true
        input: true
    }
    VolumeControl {
        Layout.fillWidth: true
        input: true
    }
}
