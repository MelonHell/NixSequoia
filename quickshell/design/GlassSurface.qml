import QtQuick
import Quickshell

Item {
    id: surface
    required property point windowOrigin
    readonly property bool software: GraphicsInfo.api === GraphicsInfo.Software

    // Top-left quarter of the fill and inside stroke in Figma instance 0:61.
    // Figma exports three cubics for radius 16 with 60% corner smoothing.
    readonly property string outerCorner: "M0 25.6 C0 16.63916 0 12.15874 1.743896 8.736152 "
        + "C3.27787 5.725559 5.725559 3.27787 8.736152 1.743896 C12.15874 0 16.63916 0 25.6 0"
    readonly property string innerCorner: "M1 25.6 C1 21.103079 1.000778 17.790529 1.214666 15.172663 "
        + "C1.4276 12.56647 1.846755 10.736968 2.634902 9.190143 "
        + "C4.073003 6.367711 6.367711 4.073003 9.190143 2.634902 "
        + "C10.736968 1.846755 12.566471 1.4276 15.172664 1.214666 "
        + "C17.790531 1.000778 21.103081 1 25.6 1"
    readonly property real cornerExtent: 25.6
    readonly property real cornerScale: Math.max(0, Math.min(1, width / (2 * cornerExtent), height / (2 * cornerExtent)))
    readonly property rect blurBounds: {
        const left = Math.round(windowOrigin.x)
        const top = Math.round(windowOrigin.y)
        return Qt.rect(left, top, Math.max(0, Math.round(windowOrigin.x + width) - left),
            Math.max(0, Math.round(windowOrigin.y + height) - top))
    }
    readonly property int cornerRows: Math.min(blurBounds.height, Math.ceil(cornerExtent * cornerScale))
    Path { id: contour; PathSvg { path: surface.outerCorner } }

    function insetAt(y: real): int {
        let low = 0, high = 1
        for (let i = 0; i < 14; ++i) {
            const mid = (low + high) / 2
            if (contour.pointAtPercent(mid).y * cornerScale > y) low = mid
            else high = mid
        }
        return Math.round(contour.pointAtPercent((low + high) / 2).x * cornerScale)
    }

    readonly property Region blurRegion: Region {
        x: surface.blurBounds.x
        y: surface.blurBounds.y + surface.cornerRows
        width: surface.blurBounds.width
        height: Math.max(0, surface.blurBounds.height - 2 * surface.cornerRows)
    }
    Instantiator {
        // Quickshell removes destroyed children without marking the blur region dirty.
        model: Math.ceil(surface.cornerExtent)
        onObjectAdded: (index, band) => surface.blurRegion.regions.push(band)
        delegate: Region {
            id: band
            required property int index
            readonly property int inset: surface.insetAt(index + 0.5)
            x: surface.blurBounds.x + inset
            y: surface.blurBounds.y + index
            width: Math.max(0, surface.blurBounds.width - 2 * inset)
            height: index < surface.cornerRows ? 1 : 0
            Region {
                x: band.x; width: band.width; height: band.height
                y: surface.blurBounds.y + surface.blurBounds.height - band.index - 1
            }
        }
    }

    Image {
        id: coverage
        visible: false
        // Alpha covers the whole plate. Red covers only its inside stroke.
        source: "data:image/svg+xml," + encodeURIComponent(
            '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32">'
            + '<path fill="white" d="' + surface.outerCorner + ' H32 V32 H0 Z"/>'
            + '<path fill="black" d="' + surface.innerCorner + ' H32 V32 H1 Z"/></svg>')
        sourceSize: Qt.size(Math.ceil(32 * Screen.devicePixelRatio), Math.ceil(32 * Screen.devicePixelRatio))
        smooth: true
    }
    ShaderEffect {
        visible: !surface.software && surface.width > 0 && surface.height > 0
        anchors.fill: parent
        property var cornerMask: coverage
        property color tint: Theme.glass(Theme.palette.surface.sidebar, true)
        property color stroke: Theme.materials.dock.insideStroke
        property real strokeAlpha: Theme.materials.dock.additiveStroke ? 0 : stroke.a
        property vector2d surfaceSize: Qt.vector2d(surface.width, surface.height)
        property real cornerScale: surface.cornerScale
        fragmentShader: Qt.resolvedUrl("GlassSurface.frag.qsb")
    }
    Rectangle {
        anchors.fill: parent
        visible: surface.software
        radius: 16 * surface.cornerScale
        color: Theme.palette.surface.sidebar
        border.color: Theme.materials.dock.insideStroke
    }
}
