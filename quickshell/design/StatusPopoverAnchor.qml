import QtQuick

Item {
    id: anchor
    required property Item button
    required property PopoverHost host
    parent: button

    // Qt Wayland places a plain Popup.Window at its parent item's top edge.
    y: button.height
    width: button.width
    height: 1

    function popupX(popupWidth: real): real {
        let sceneX = 0
        // The buttons live in Row and Layout containers. Reading each x also
        // watches geometry changes while the native popup is open.
        for (let item = anchor; item && item !== host.panelContent; item = item.parent)
            sceneX += item.x
        const left = host.edge
        const right = host.availableWidth + left
        const popupLeft = Math.max(left, Math.min(Math.floor(sceneX + width - popupWidth), Math.floor(right - popupWidth)))
        // Qt positions the window from the right edge of its 1 px native anchor.
        return popupLeft - 1 - sceneX
    }
    containmentMask: QtObject {
        function contains(point: point): bool {
            return anchor.button.contains(anchor.mapToItem(anchor.button, point))
        }
    }
}
