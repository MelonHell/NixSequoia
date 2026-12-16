import QtQuick
import Quickshell
import Quickshell.Wayland

// The root of an overlay window: transparent, with the shell palette, a layer-shell namespace, layer and keyboard policy.
PanelWindow {
    property string namespace
    property int layer: WlrLayer.Top
    property int keyboardFocus: WlrKeyboardFocus.None

    color: "transparent"
    contentItem.palette: Theme.controls
    WlrLayershell.namespace: namespace
    WlrLayershell.layer: layer
    WlrLayershell.keyboardFocus: keyboardFocus
}
