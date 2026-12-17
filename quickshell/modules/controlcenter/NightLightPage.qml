import QtQuick
import QtQuick.Layouts
import qs.design
import qs.i18n
import qs.services

ColumnLayout {
    id: page
    signal dismissRequested()
    spacing: 6

    ShellToggleRow {
        Layout.fillWidth: true
        label: I18n.strings.nightLight
        checked: HardwareControls.nightLightEnabled
        onToggled: checked => HardwareControls.setNightLight(checked)
    }

    LevelSlider {
        Layout.fillWidth: true
        title: I18n.strings.nightLightTemperature.arg(HardwareControls.nightLightConfiguredTemperature)
        minimum: 1700
        maximum: 6500
        stepSize: 100
        value: HardwareControls.nightLightConfiguredTemperature
        onMoved: value => HardwareControls.setNightLightTemperature(Math.round(value))
    }

    ShellSeparator { Layout.fillWidth: true }

    ShellMenuItem {
        Layout.fillWidth: true
        text: I18n.strings.nightLightSettings
        standalone: true
        onTriggered: {
            page.dismissRequested()
            SystemStatus.settings("kcm_nightlight")
        }
    }
}
