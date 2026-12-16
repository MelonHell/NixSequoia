import QtQuick
import qs.design
import qs.i18n
import qs.services

RadioMenu {
    id: layouts
    readonly property var keyboard: SystemStatus.keyboard

    labels: Array.from(keyboard.layoutsList, layout => layout.longName || layout.displayName || layout.shortName)
    current: keyboard.layout
    onPicked: index => keyboard.layout = index

    ShellMenuSeparator { visible: layouts.keyboard.layoutsList.length > 0 }
    ShellMenuItem {
        text: I18n.strings.keyboardSettings
        onTriggered: SystemStatus.settings("kcm_keyboard")
    }
}
