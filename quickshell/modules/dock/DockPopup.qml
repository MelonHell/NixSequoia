import QtQuick
import qs.design
import Quickshell
import Quickshell.Wayland
import Sequoia.Material

PopupWindow {
    id: popup
    required property DockTile owner
    readonly property ShellScreen ownerScreen: owner?.dock?.screen ?? null
    property bool callout: false
    readonly property int tailHeight: callout ? Theme.size.tail : 0
    readonly property real tailX: {
        if (!owner || !owner.dock || !ownerScreen) return width / 2
        const iconX = owner.dock.rowLeft + owner.x + owner.tooltipAnchor.x
        const edge = 6
        const popupX = Math.max(edge, Math.min(ownerScreen.width - width - edge, iconX - width / 2))
        return iconX - popupX
    }
    anchor.item: callout ? owner.popupAnchor : owner
    DockHold { dock: popup.owner.dock; active: popup.visible; heldPopup: popup }
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top
    anchor.adjustment: PopupAdjustment.SlideX | PopupAdjustment.SlideY
    visible: false
    contentItem.palette: Theme.controls
    color: "transparent"
    BackgroundEffect.blurRegion: BlurRegion { surface: popup.callout ? calloutBlurSurface : popupSurface }

    function open() { if (ownerScreen) visible = true }
    function close() { visible = false }
    onOwnerScreenChanged: if (visible) close()

    PopupSurface {
        id: popupSurface
        visible: !popup.callout
        anchors.fill: parent
        radius: Theme.metrics.popupRadius
        dense: true
        blur: PopupSurface.Window
    }
    Rectangle {
        id: calloutBlurSurface
        visible: popup.callout
        color: "transparent"
        x: 1.5
        y: 1.5
        width: Math.max(0, popup.width - 3)
        height: Math.max(0, popup.height - Theme.size.tail - 3)
        radius: calloutSurface.radius
    }
    Callout {
        id: calloutSurface
        visible: popup.callout
        anchors.fill: parent
        radius: Theme.metrics.popupRadius
        shadow: true
        blurred: true
        windowBlur: true
        tailX: popup.tailX
    }
    PopupOpener {
        opener: popup.owner
        active: popup.visible && popup.grabFocus && !!popup.owner
        onPressed: popup.close()
    }
    Shortcut { sequence: "Escape"; enabled: popup.visible && popup.grabFocus; onActivated: popup.close() }
}
