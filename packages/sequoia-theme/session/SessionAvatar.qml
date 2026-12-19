import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

Item {
    id: avatarRoot
    property url source

    readonly property bool hasImage: String(source || "").length > 0

    anchors.horizontalCenter: parent.horizontalCenter
    width: SessionStyle.layout.avatarSize
    height: width

    // Default macOS Sequoia circular user silhouette when no custom face image is set.
    Rectangle {
        visible: !avatarRoot.hasImage
        anchors.fill: parent
        radius: height / 2
        color: "#66ffffff"

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: "transparent"
                strokeWidth: 0
                fillColor: SessionStyle.colors.foreground
                fillRule: ShapePath.WindingFill
                PathSvg {
                    path: "M 28,12.5 A 7.8,7.8 0 1,0 28,28.1 A 7.8,7.8 0 1,0 28,12.5 Z "
                        + "M 10.6,44.5 C 12.2,35.2 18.8,31.5 28,31.5 C 37.2,31.5 43.8,35.2 45.4,44.5 A 24,24 0 0,1 10.6,44.5 Z"
                }
            }
        }
    }

    Kirigami.Avatar {
        visible: avatarRoot.hasImage
        anchors.fill: parent
        source: avatarRoot.source
        padding: 0
        background: null
        sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
        color: SessionStyle.colors.foreground
    }
}
