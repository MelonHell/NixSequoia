import QtQuick

Rectangle {
    color: SessionStyle.colors.backdrop

    Image {
        anchors.fill: parent
        // Zero sourceSize means a full-size decode, so wait until the item has a size.
        source: width > 0 ? Qt.resolvedUrl("wallpaper.png") : ""
        fillMode: Image.PreserveAspectCrop
        // The artwork is 3840x2160; decode it at the screen size, wide enough to cover a 16:9 crop.
        asynchronous: true
        sourceSize.width: Math.max(width, height * 16 / 9) * Screen.devicePixelRatio
    }
}
