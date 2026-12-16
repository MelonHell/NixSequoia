import QtQuick
import QtQuick.Controls

// Not ShellMenu: that one needs the native Sequoia.Material plugin, which the lock screen does not load.
// The lock screen declares plain MenuItems (with icons), so the palette keeps the selection colors they read.
Menu {
    palette.window: Theme.palette.surface.menu
    palette.base: Theme.palette.surface.menu
    palette.text: Theme.palette.text.label
    palette.windowText: Theme.palette.text.label
    palette.buttonText: Theme.palette.text.label
    palette.accent: Theme.palette.control.accent
    palette.highlight: Theme.palette.selection.activeBackground
    palette.highlightedText: Theme.palette.selection.foreground

    background: Rectangle {
        implicitWidth: 180
        radius: Theme.radius.menu
        color: Theme.glass(Theme.palette.surface.menu, false)
        border.width: 1
        border.color: Theme.palette.state.strongBorder
    }
}
