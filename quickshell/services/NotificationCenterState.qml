pragma Singleton
import QtQuick
import Quickshell

// Which notification center is open and on which screen; the banners and do-not-disturb rules read it.
Singleton {
    property QtObject activeCenter
    readonly property ShellScreen screen: activeCenter?.targetScreen ?? null
    readonly property bool open: !!screen
}
