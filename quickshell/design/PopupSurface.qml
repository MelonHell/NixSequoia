import QtQuick
import Sequoia.Material

// A rounded surface for menus and popovers. blur says who blurs behind it: Popup (a Qt popup window,
// done here), Window (a Quickshell window blurs the surface's contour itself), or Off (a plainer fill, nothing behind to blur).
Rectangle {
    id: surface
    enum Blur { Off, Popup, Window }
    property int blur: PopupSurface.Popup
    property bool dense: false
    property color tint: Theme.materials.glassSurface
    property alias popupOnly: popupBlur.popupOnly

    radius: Theme.metrics.menuRadius
    color: dense ? Theme.menuGlass(tint, blur !== PopupSurface.Off) : Theme.glass(tint, blur !== PopupSurface.Off)
    border.color: Theme.palette.state.strongBorder
    PopupBlur { id: popupBlur; visible: surface.blur === PopupSurface.Popup; anchors.fill: parent; radius: parent.radius }
}
