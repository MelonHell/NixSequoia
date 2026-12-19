import QtQuick
import qs.design

ShellMenu {
    id: menu
    required property var dock

    bottomPadding: contentPadding + Theme.size.tail

    background: Callout {
        tint: Theme.palette.surface.menu
        radius: Theme.metrics.menuRadius
        blurred: menu.blurred
        shadow: true
        tailX: width / 2
    }

    function popupForTile(tile: Item, modifiers: int) {
        popup(tile, Math.round((tile.interactiveWidth - implicitWidth) / 2), -implicitHeight - 2)
    }

    DockHold { dock: menu.dock; active: menu.visible; heldPopup: menu }
}
