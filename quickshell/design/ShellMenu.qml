import QtQuick
import QtQuick.Controls.Basic as Controls
import Sequoia.Material

Controls.Menu {
    id: menu
    property Item opener
    // False for a menu drawn inside a window that is already blurred.
    property bool blurred: true
    readonly property int contentPadding: 5
    readonly property int screenMargin: 4
    readonly property int anchorOverlap: 3
    readonly property int minimumContentWidth: 194

    function popupBelow(button: Item, x): void {
        opener = button
        const offset = x === undefined ? button.width - (width > 0 ? width : implicitWidth) : x
        // Let the opener handle repeat clicks before Qt can dismiss and replay them.
        closePolicy = Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnPressOutsideParent
        topInset = Theme.metrics.menuBarPopupGap
        popup(button, offset, button.height)
    }

    function toggleBelow(button: Item, x): void {
        if (visible) dismiss()
        else popupBelow(button, x)
    }

    popupType: Controls.Popup.Window
    palette: Theme.controls
    padding: contentPadding
    topPadding: padding + topInset
    margins: screenMargin
    overlap: anchorOverlap
    font.family: Theme.type.family
    font.pixelSize: Theme.type.body
    implicitWidth: {
        let widest = minimumContentWidth
        for (let i = 0; i < count; i++)
            widest = Math.max(widest, itemAt(i)?.implicitWidth ?? 0)
        return Math.ceil(widest) + leftPadding + rightPadding
    }
    delegate: ShellMenuItem {}
    background: PopupSurface {
        dense: true
        tint: Theme.materials.glassSurface
        blur: menu.blurred ? PopupSurface.Popup : PopupSurface.Off
        PopupOpener {
            opener: menu.opener
            active: menu.visible && !!menu.opener
            onPressed: menu.dismiss()
        }
    }
}
