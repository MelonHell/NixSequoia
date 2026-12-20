import QtQuick
import QtQuick.Shapes
import Sequoia.Material

// A body with a tail on one edge: the fill, the strokes and the blur mask come from one contour.
Item {
    id: callout
    property real tailX: width / 2
    property bool tailTop: false
    property real radius: Theme.radius.control
    property real tailMargin: radius + 10
    // The extra outer stroke that lifts a floating bubble off what is under it.
    property bool shadow: false
    property bool blurred: false
    // Set true when the host Quickshell window manages blur via BackgroundEffect.blurRegion.
    property bool windowBlur: false
    property color tint: Theme.materials.glassSurface
    readonly property int tailHeight: Theme.size.tail
    readonly property real bodyHeight: height - tailHeight
    readonly property real tail: Math.max(tailMargin, Math.min(width - tailMargin, tailX))

    // The stroke is centred on the contour, so the contour sits half a stroke inside the item.
    readonly property string outline: {
        const inset = shadow ? 1.5 : 0.5
        const left = inset, top = inset, right = width - inset, bottom = bodyHeight - inset
        if (right <= left || bottom <= top) return ""
        const r = Math.max(0, Math.min(radius, (right - left) / 2, (bottom - top) / 2))
        const tailInset = Math.min(tailMargin, (right - left) / 2)
        const t = Math.max(left + tailInset, Math.min(right - tailInset, tailX))
        return `M ${left + r} ${top} H ${right - r} Q ${right} ${top} ${right} ${top + r}
            V ${bottom - r} Q ${right} ${bottom} ${right - r} ${bottom} H ${t + 9.5}
            Q ${t + 6.5} ${bottom} ${t + 4.5} ${bottom + 2.5} L ${t + 1.5} ${bottom + 6.5}
            Q ${t} ${bottom + 9} ${t - 1.5} ${bottom + 6.5} L ${t - 4.5} ${bottom + 2.5}
            Q ${t - 6.5} ${bottom} ${t - 9.5} ${bottom} H ${left + r}
            Q ${left} ${bottom} ${left} ${bottom - r} V ${top + r} Q ${left} ${top} ${left + r} ${top} Z`
    }

    component Outline: ShapePath {
        joinStyle: ShapePath.RoundJoin
        PathSvg { path: callout.outline }
    }

    PopupBlur {
        y: callout.tailTop ? callout.tailHeight : 0
        width: callout.width
        height: callout.bodyHeight
        radius: callout.radius
        visible: callout.blurred && !callout.windowBlur
    }

    Shape {
        anchors.fill: parent
        transform: Scale {
            origin.y: callout.height / 2
            yScale: callout.tailTop ? -1 : 1
        }
        preferredRendererType: Shape.CurveRenderer
        Outline {
            strokeWidth: 3
            strokeColor: callout.shadow ? Theme.palette.state.popupShadow : "transparent"
            fillColor: "transparent"
        }
        Outline {
            strokeWidth: 1
            strokeColor: Theme.palette.state.strongBorder
            fillColor: Theme.menuGlass(callout.tint, callout.blurred)
        }
    }
}
