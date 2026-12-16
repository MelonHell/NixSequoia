import QtQuick
import org.kde.kirigami as Kirigami

Kirigami.Avatar {
    anchors.horizontalCenter: parent.horizontalCenter
    width: SessionStyle.layout.avatarSize
    height: width
    padding: 0
    background: null
    sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
    icon.name: "user-identity"
    color: SessionStyle.colors.foreground
}
