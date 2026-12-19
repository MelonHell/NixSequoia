import QtQuick
import QtQuick.Effects

Item {
    id: surface

    property Item backdrop
    property bool buttonFocused

    readonly property bool frosted: GraphicsInfo.api !== GraphicsInfo.Software
        && backdrop !== null && Window.window !== null && backdrop.Window.window === Window.window

    function scheduleSampleUpdate() {
        if (surface.frosted && width > 0 && height > 0)
            sample.scheduleUpdate()
    }

    Component.onCompleted: Qt.callLater(scheduleSampleUpdate)
    onXChanged: Qt.callLater(scheduleSampleUpdate)
    onYChanged: Qt.callLater(scheduleSampleUpdate)
    onWidthChanged: Qt.callLater(scheduleSampleUpdate)
    onHeightChanged: Qt.callLater(scheduleSampleUpdate)
    onFrostedChanged: Qt.callLater(scheduleSampleUpdate)
    onVisibleChanged: if (visible) Qt.callLater(scheduleSampleUpdate)

    Connections {
        target: surface.backdrop
        ignoreUnknownSignals: true
        function onReadyChanged() { Qt.callLater(surface.scheduleSampleUpdate) }
        function onWidthChanged() { Qt.callLater(surface.scheduleSampleUpdate) }
        function onHeightChanged() { Qt.callLater(surface.scheduleSampleUpdate) }
    }

    Timer {
        interval: 250
        running: surface.frosted && surface.visible
        onTriggered: surface.scheduleSampleUpdate()
    }

    ShaderEffectSource {
        id: sample
        anchors.fill: parent
        sourceItem: surface.frosted ? surface.backdrop : null
        readonly property point origin: {
            if (!surface.frosted) {
                return Qt.point(0, 0);
            }
            let horizontal = 0;
            let vertical = 0;
            for (let item = surface; item; item = item.parent) {
                horizontal += item.x;
                vertical += item.y;
            }
            return surface.backdrop.mapFromItem(null, horizontal, vertical);
        }
        sourceRect: Qt.rect(origin.x, origin.y, width, height)
        live: false
        visible: false
    }

    Rectangle {
        id: mask
        anchors.fill: parent
        radius: height / 2
        layer.enabled: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: sample
        visible: surface.frosted
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 1
        blurMax: 64
        maskEnabled: true
        maskSource: mask
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: SessionStyle.colors.passwordSurface
        border.color: surface.buttonFocused ? SessionStyle.colors.passwordFocus : "transparent"
    }
}
