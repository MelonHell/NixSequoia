import QtQuick
import Quickshell

// What a panel tells its popovers: where they may open and when one shows or hides. The shell connects the signals to its services.
QtObject {
    required property Item panelContent
    required property ShellScreen screen
    readonly property int edge: 4
    readonly property int availableWidth: Math.max(1, Math.min(screen?.width ?? 1, panelContent?.width ?? 1) - 2 * edge)

    signal popoverShown(QtObject popover)
    // The popover window is active, so it holds the keyboard.
    signal popoverActivated(QtObject popover)
    signal popoverHidden(QtObject popover)
}
