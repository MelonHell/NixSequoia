import QtQuick

// A bar button that owns its popover and the anchor the popover opens from.
StatusButton {
    id: button
    required property PopoverHost host
    property StatusPopover popover
    // A button with its own click logic sets this to false and opens the popover itself.
    property bool autoToggle: true
    readonly property StatusPopoverAnchor anchor: StatusPopoverAnchor { button: button; host: button.host }

    selected: popover?.visible ?? false
    onClicked: {
        if (autoToggle && popover) popover.visible ? popover.close() : popover.open()
    }
    Component.onCompleted: if (popover && !popover.anchorItem) popover.anchorItem = anchor
}
