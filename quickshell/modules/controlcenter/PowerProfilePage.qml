import QtQuick
import QtQuick.Layouts
import qs.design
import qs.i18n
import qs.services

ColumnLayout {
    id: page
    signal dismissRequested()
    spacing: 6

    function profileLabel(name: string): string {
        switch (name) {
        case "power-saver": return I18n.strings.powerProfileSaver
        case "balanced": return I18n.strings.powerProfileBalanced
        case "performance": return I18n.strings.powerProfilePerformance
        default: return name
        }
    }

    Repeater {
        model: HardwareControls.powerProfiles
        ShellMenuItem {
            required property string modelData
            Layout.fillWidth: true
            text: page.profileLabel(modelData)
            standalone: true
            checkable: true
            checked: HardwareControls.powerProfile === modelData
            onTriggered: HardwareControls.setPowerProfile(modelData)
        }
    }

    ShellSeparator { Layout.fillWidth: true }

    ShellMenuItem {
        Layout.fillWidth: true
        text: I18n.strings.powerSettings
        standalone: true
        onTriggered: {
            page.dismissRequested()
            SystemStatus.settings("kcm_powerdevilprofilesconfig")
        }
    }
}
