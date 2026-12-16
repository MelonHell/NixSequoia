import QtQuick
import qs.design
import qs.services

PopoverHost {
    id: controller
    property var owners: []
    readonly property bool held: owners.length > 0

    // Tracks which popups are open on this panel; the window focus bookkeeping is shared in PopupFocus.
    // A popup takes the keyboard only through its own grab: the panel keeps no focus for it (the active window stays active).
    function show(owner): void {
        if (owners.includes(owner)) return
        PopupFocus.open(owner, screen, false)
        owners = [...owners, owner]
    }

    function capture(owner): void {
        if (owner.contentItem?.Window.window?.active)
            PopupFocus.capture(owner)
    }

    function hide(owner): void {
        owners = owners.filter(entry => entry !== owner)
        PopupFocus.close(owner)
    }

    onPopoverShown: popover => show(popover)
    onPopoverActivated: popover => capture(popover)
    onPopoverHidden: popover => hide(popover)
    // A popover destroyed before its popup reports closing must not leave PopupFocus waiting for it.
    Component.onDestruction: owners.forEach(owner => PopupFocus.close(owner))
}
