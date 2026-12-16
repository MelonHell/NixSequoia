import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.design

ShellWindow {
    id: tooltip
    required property ShellScreen targetScreen
    required property Item panelContent
    property TrayItemButton owner
    property StatusPopover overflowPopover
    readonly property int gap: 4
    readonly property point ownerBottom: {
        if (!owner) return Qt.point(0, 0)
        if (owner.Window.window === panelContent.Window.window)
            return owner.mapToItem(panelContent, owner.width / 2, owner.height)
        if (overflowPopover && overflowPopover.anchorItem && overflowPopover.contentItem) {
            const inside = owner.mapToItem(overflowPopover.contentItem, owner.width / 2, owner.height)
            const origin = overflowPopover.anchorItem.mapToItem(panelContent,
                overflowPopover.anchorItem.popupX(overflowPopover.width), overflowPopover.lead)
            return Qt.point(origin.x + overflowPopover.leftPadding + inside.x,
                origin.y + overflowPopover.topPadding + inside.y)
        }
        return Qt.point(0, 0)
    }

    // A separate input-transparent surface can extend past the bar without
    // joining Qt's popup stack or changing the overflow grid's grab.
    anchors { top: true; left: true; right: true }
    screen: targetScreen
    margins.top: Math.max(0, Math.min((targetScreen?.height ?? 0) - bubble.height, Math.round(ownerBottom.y + gap)))
    implicitHeight: bubble.height
    exclusionMode: ExclusionMode.Ignore
    // KWin uses the namespace to exclude tooltips from window-scale animations.
    namespace: "tooltip"
    layer: WlrLayer.Overlay
    mask: Region {}
    // The surface appears only once the bubble's delay has passed, not from the start of the hover.
    visible: !!targetScreen && bubble.ready

    Tooltip {
        id: bubble
        subject: tooltip.owner?.tooltipEligible ? tooltip.owner : null
        title: tooltip.owner?.text ?? ""
        description: tooltip.owner?.tooltipDescription ?? ""
        anchorX: tooltip.ownerBottom.x
        arrowUp: true
    }
}
