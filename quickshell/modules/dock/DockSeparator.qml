import QtQuick
import qs.design

ShaderEffect {
    required property real shelfHeight
    readonly property real topInset: shelfHeight * 9 / 64
    property color stroke: Theme.materials.dock.separatorStroke
    property real strokeAlpha: Theme.materials.dock.additiveStroke ? 0 : stroke.a
    width: 1
    // The 22 × 64 master is stretched vertically to the height of the plate.
    height: shelfHeight * 45 / 64
    property real lineHeight: height
    fragmentShader: Qt.resolvedUrl("DockSeparator.frag.qsb")
}
