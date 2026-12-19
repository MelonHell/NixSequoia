import QtQuick
import QtCore
import QtQuick.Dialogs as Dialogs
import Quickshell
import Sequoia.Launcher
import qs.design
import qs.i18n
import qs.services
import qs.settings

ShellMenu {
    id: desktopMenu
    required property int section
    title: [I18n.strings.fileMenu, I18n.strings.goMenu, I18n.strings.viewMenu][section]
    signal applicationsRequested()

    Dialogs.FileDialog {
        id: wallpaperPicker
        title: I18n.strings.selectWallpaper
        currentFolder: StandardPaths.writableLocation(StandardPaths.PicturesLocation)
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.avif)"]
        onAccepted: {
            const picked = String(selectedFile)
            if (picked.length > 0)
                ShellPreferences.setWallpaper(picked)
        }
    }

    readonly property var entries: [
        [[I18n.strings.newWindow, () => ApplicationLauncher.run("dolphin", ["--new-window"])]],
        [[I18n.strings.homeFolder, () => ApplicationLauncher.open(StandardPaths.writableLocation(StandardPaths.HomeLocation))],
         [I18n.strings.downloads, () => ApplicationLauncher.open(StandardPaths.writableLocation(StandardPaths.DownloadLocation))],
         [I18n.strings.trash, () => ApplicationLauncher.open("trash:/")],
         [I18n.strings.applications, () => applicationsRequested()]],
        [[I18n.strings.changeWallpaper, () => {
            if (Quickshell.env("SEQUOIA_DESKTOP") !== "0") wallpaperPicker.open()
            else SystemStatus.settings("kcm_wallpaper")
         }],
         [I18n.strings.displaySettings, () => SystemStatus.settings("kcm_kscreen")]]
    ]
    Repeater {
        model: desktopMenu.entries[desktopMenu.section]
        ShellMenuItem {
            required property var modelData
            text: modelData[0]
            onTriggered: modelData[1]()
        }
    }
}
