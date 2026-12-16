import QtQuick
import qs.design
import Quickshell
import Quickshell.Wayland

PopupWindow {
    id: popup
    required property DockTile owner
    readonly property ShellScreen ownerScreen: owner?.dock?.screen ?? null
    anchor.item: owner
    DockHold { dock: popup.owner.dock; active: popup.visible; heldPopup: popup }
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top
    anchor.adjustment: PopupAdjustment.SlideX | PopupAdjustment.SlideY
    visible: false
    contentItem.palette: Theme.controls
    color: "transparent"
    BackgroundEffect.blurRegion: BlurRegion { surface: popupSurface }

    function open() { if (ownerScreen) visible = true }
    function close() { visible = false }
    onOwnerScreenChanged: if (visible) close()

    PopupSurface {
        id: popupSurface
        anchors.fill: parent
        radius: Theme.metrics.popupRadius
        tint: Theme.palette.surface.menu
        blur: PopupSurface.Window
    }
    Shortcut { sequence: "Escape"; enabled: popup.visible && popup.grabFocus; onActivated: popup.close() }
}
