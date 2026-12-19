import QtQuick
import QtQuick.Effects
import org.kde.plasma.clock as PlasmaClock
import org.kde.kworkspace as Workspace

Item {
    id: clock

    property Item backdrop
    readonly property real screenHeight: parent ? parent.height : 720
    property date now: new Date()
    readonly property var locale: Qt.locale()
    readonly property bool frosted: GraphicsInfo.api !== GraphicsInfo.Software
        && backdrop !== null && Window.window !== null && backdrop.Window.window === Window.window

    anchors.horizontalCenter: parent.horizontalCenter
    y: Math.round(screenHeight * 0.09)
    implicitWidth: Math.max(dateLabel.implicitWidth, timeLabel.implicitWidth)
    implicitHeight: timeLabel.y + timeLabel.implicitHeight

    function scheduleBackdropUpdate() {
        if (clock.frosted && width > 0 && height > 0)
            backdropSlice.scheduleUpdate()
    }

    function scheduleGlyphUpdate() {
        if (clock.frosted && width > 0 && height > 0)
            glyphLayer.scheduleUpdate()
    }

    function refresh() {
        const current = new Date()
        if (Math.floor(current.getTime() / 60000) !== Math.floor(now.getTime() / 60000)) {
            now = current
            Qt.callLater(scheduleGlyphUpdate)
        }
        // Keep the next minute scheduled even if Plasma's timer stops ticking after a clock step.
        minuteBoundary.interval = 60000 - current.getSeconds() * 1000 - current.getMilliseconds() + 25
        minuteBoundary.restart()
    }

    Component.onCompleted: {
        refresh()
        Qt.callLater(scheduleBackdropUpdate)
        Qt.callLater(scheduleGlyphUpdate)
    }

    onXChanged: Qt.callLater(scheduleBackdropUpdate)
    onYChanged: Qt.callLater(scheduleBackdropUpdate)
    onWidthChanged: {
        Qt.callLater(scheduleBackdropUpdate)
        Qt.callLater(scheduleGlyphUpdate)
    }
    onHeightChanged: {
        Qt.callLater(scheduleBackdropUpdate)
        Qt.callLater(scheduleGlyphUpdate)
    }
    onFrostedChanged: {
        Qt.callLater(scheduleBackdropUpdate)
        Qt.callLater(scheduleGlyphUpdate)
    }

    Connections {
        target: clock.backdrop
        ignoreUnknownSignals: true
        function onReadyChanged() { Qt.callLater(clock.scheduleBackdropUpdate) }
        function onWidthChanged() { Qt.callLater(clock.scheduleBackdropUpdate) }
        function onHeightChanged() { Qt.callLater(clock.scheduleBackdropUpdate) }
    }

    // One-shot refresh after wallpaper plugins finish painting their first frame.
    Timer {
        interval: 250
        running: clock.frosted
        onTriggered: {
            clock.scheduleBackdropUpdate()
            clock.scheduleGlyphUpdate()
        }
    }

    ShaderEffectSource {
        id: backdropSlice

        readonly property point origin: clock.frosted ? clock.parent.mapToItem(clock.backdrop, clock.x, clock.y) : Qt.point(0, 0)

        anchors.fill: parent
        sourceItem: clock.frosted ? clock.backdrop : null
        sourceRect: Qt.rect(origin.x, origin.y, width, height)
        live: false
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: backdropSlice
        visible: clock.frosted
        autoPaddingEnabled: false
        blurEnabled: true
        blur: 0.8
        blurMax: Math.round(Math.max(12, Math.min(64, clock.screenHeight * 0.028)))
        maskEnabled: true
        maskSource: glyphLayer
    }

    Item {
        id: glyphs

        anchors.fill: parent
        opacity: clock.frosted ? 1 : SessionStyle.colors.clockOpacity

        Text {
            id: dateLabel

            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.now.toLocaleDateString(clock.locale, "dddd, d MMMM")
            color: SessionStyle.colors.foreground
            font.family: SessionStyle.fonts.display
            font.weight: Font.DemiBold
            font.pixelSize: Math.round(Math.max(16, clock.screenHeight * 0.0286))
        }

        Text {
            id: timeLabel

            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(clock.screenHeight * 0.025)
            text: clock.now.toLocaleTimeString(clock.locale, "hh:mm")
            color: SessionStyle.colors.foreground
            font.family: SessionStyle.fonts.rounded
            font.weight: Font.Medium
            font.pixelSize: Math.round(Math.max(52, clock.screenHeight * 0.118))
            font.letterSpacing: -0.75
        }
    }

    ShaderEffectSource {
        id: glyphLayer

        anchors.fill: parent
        sourceItem: clock.frosted ? glyphs : null
        hideSource: clock.frosted
        live: false
        visible: clock.frosted
        opacity: SessionStyle.colors.clockOpacity
    }

    PlasmaClock.Clock {
        trackSeconds: false
        onTimeChanged: clock.refresh()
    }

    Workspace.SessionManagement {
        onResumingFromSuspend: clock.refresh()
    }

    Timer {
        id: minuteBoundary
        onTriggered: clock.refresh()
    }
}
