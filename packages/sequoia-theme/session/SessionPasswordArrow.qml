import QtQuick
import QtQuick.Shapes

Item {
    id: glyph

    property bool mirrored
    property bool highlighted

    Shape {
        anchors.centerIn: parent
        width: 22
        height: 22
        preferredRendererType: Shape.CurveRenderer
        transform: Translate { x: glyph.mirrored ? -1 : 1 }

        ShapePath {
            strokeWidth: 1.75
            strokeColor: glyph.highlighted
                ? SessionStyle.colors.passwordArrowHighlight : SessionStyle.colors.passwordArrow
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathAngleArc {
                centerX: 11
                centerY: 11
                radiusX: 10
                radiusY: 10
                startAngle: 0
                sweepAngle: 360
            }
            PathSvg {
                path: glyph.mirrored ? "M 15.5,11 H 6.5 M 10.5,7.5 L 6.5,11 L 10.5,14.5"
                    : "M 6.5,11 H 15.5 M 11.5,7.5 L 15.5,11 L 11.5,14.5"
            }
        }
    }
}
