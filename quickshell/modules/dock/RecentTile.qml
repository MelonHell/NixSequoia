import qs.design
import QtQuick
import Sequoia.Launcher
import qs.i18n
import qs.services
import qs.settings

DockTile {
    id: lastApp
    required property var modelData
    title: modelData.name; icon: modelData.icon; menu: recentMenu
    onActivated: { launchAnimation(); ApplicationLauncher.launch(modelData.id) }
    DockMenu {
        id: recentMenu
        dock: lastApp.dock
        ShellMenuItem {
            text: I18n.strings.pin
            onTriggered: TaskService.pin(lastApp.modelData.id)
        }
        ShellMenuItem {
            text: I18n.strings.forgetRecent
            onTriggered: ShellPreferences.forget(lastApp.modelData.id)
        }
    }
}
