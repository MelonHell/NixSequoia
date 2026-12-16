import QtQuick
import qs.design

ShellMenu {
    id: menu
    required property var dock

    function popupForTile(tile: Item, modifiers: int) {
        popup(tile, Math.round((tile.width - implicitWidth) / 2), -implicitHeight - 5)
    }

    DockHold { dock: menu.dock; active: menu.visible; heldPopup: menu }
}
