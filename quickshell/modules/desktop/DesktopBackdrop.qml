import QtQuick
import QtCore
import QtQuick.Dialogs as Dialogs
import Quickshell
import Quickshell.Wayland
import Sequoia.Launcher
import qs.design
import qs.i18n
import qs.services
import qs.settings

// Native Wayland desktop backdrop rendered on WlrLayer.Background when plasmashell is disabled.
ShellWindow {
    id: backdrop
    layer: WlrLayer.Background
    exclusionMode: ExclusionMode.Ignore
    keyboardFocus: WlrKeyboardFocus.None
    namespace: "sequoia-desktop"
    anchors { top: true; bottom: true; left: true; right: true }

    readonly property string configuredPath: ShellPreferences.wallpaper || Quickshell.env("SEQUOIA_WALLPAPER") || ""
    readonly property url wallpaperUrl: {
        if (!configuredPath) return ""
        if (configuredPath.startsWith("file://")) return configuredPath
        return "file://" + configuredPath
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.scheme.session.backdrop

        Image {
            id: wallpaperImage
            anchors.fill: parent
            source: width > 0 ? backdrop.wallpaperUrl : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: false
            cache: true
            smooth: true
            sourceSize.width: Math.max(width, height * 16 / 9) * Screen.devicePixelRatio
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: mouse => {
                PopupFocus.forget()
                if (mouse.button === Qt.RightButton)
                    contextMenu.popup(mouse.x, mouse.y)
            }
        }
    }

    ShellMenu {
        id: contextMenu

        ShellMenuItem {
            text: I18n.strings.changeWallpaper
            onTriggered: wallpaperPicker.open()
        }

        ShellMenuItem {
            visible: ShellPreferences.wallpaper.length > 0
            height: visible ? implicitHeight : 0
            text: I18n.strings.resetWallpaper
            onTriggered: ShellPreferences.setWallpaper("")
        }

        ShellMenuSeparator {}

        ShellMenuItem {
            text: I18n.strings.homeFolder
            onTriggered: ApplicationLauncher.open(StandardPaths.writableLocation(StandardPaths.HomeLocation))
        }

        ShellMenuSeparator {}

        ShellMenuItem {
            text: I18n.strings.displaySettings
            onTriggered: SystemStatus.settings("kcm_kscreen")
        }

        ShellMenuItem {
            text: I18n.strings.systemSettings
            onTriggered: SystemStatus.settings("")
        }
    }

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
}
