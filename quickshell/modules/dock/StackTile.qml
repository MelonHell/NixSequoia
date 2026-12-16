import qs.design
import QtQuick
import Sequoia.Launcher
import qs.services
import qs.i18n

DockTile {
    id: tile
    required property FolderContents folder
    title: folder.trash ? I18n.strings.trash : folder.removable ? folder.name : I18n.strings.downloads
    icon: folder.trash ? (folder.fileCount ? "user-trash-full" : "user-trash")
                       : (folder.removable ? "folder" : "folder-download")
    menu: actions
    onActivated: (button, modifiers) => {
        if (button === Qt.MiddleButton) {
            PopupFocus.forget()
            folder.openFolder()
        } else if (stack.visible) {
            stack.close()
        } else {
            stack.open()
        }
    }
    acceptsFileDrops: true
    onFilesDropped: urls => folder.receive(urls)

    DockMenu {
        id: actions
        dock: tile.dock
        ShellMenuItem {
            text: I18n.strings.openInDolphin
            onTriggered: {
                PopupFocus.forget()
                tile.folder.openFolder()
            }
        }
        ShellMenuItem {
            visible: tile.folder.trash
            enabled: tile.folder.fileCount > 0
            text: I18n.strings.emptyTrashAction
            onTriggered: emptyTrash.item?.open()
        }
        ShellMenuItem {
            visible: tile.folder.removable
            text: I18n.strings.removeFolder
            onTriggered: DockFolders.remove(tile.folder.folderUrl)
        }
        ShellMenuItem { text: I18n.strings.addFolder; onTriggered: tile.dock.chooseFolder() }
        ShellMenuItem { text: I18n.strings.dockSettings; onTriggered: tile.dock.configure() }
    }
    Loader {
        id: emptyTrash
        active: tile.folder.trash
        sourceComponent: ConfirmDialog {
            id: confirmEmpty
            // Centre on the screen; the popup coordinates are relative to the dock window.
            parent: tile.dock.contentItem
            x: (tile.dock.width - width) / 2
            y: tile.dock.height - (tile.dock.screen?.height ?? 0) / 2 - height / 2
            title: I18n.strings.emptyTrashTitle
            message: I18n.strings.emptyTrashWarning
            acceptText: I18n.strings.empty
            rejectText: I18n.strings.cancel
            onAccepted: ApplicationLauncher.run("ktrash6", ["--empty"])
            DockHold { dock: tile.dock; active: confirmEmpty.visible; heldPopup: confirmEmpty }
        }
    }
    FolderPopup { id: stack; owner: tile; folder: tile.folder }
}
