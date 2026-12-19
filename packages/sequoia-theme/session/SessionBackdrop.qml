import QtQuick

Rectangle {
    id: backdrop
    property bool asynchronous: false
    readonly property bool ready: wallpaperImage.status === Image.Ready

    color: SessionStyle.colors.backdrop

    Image {
        id: wallpaperImage
        anchors.fill: parent
        // Zero sourceSize means a full-size decode, so wait until the item has a size.
        source: width > 0 ? Qt.resolvedUrl("wallpaper.png") : ""
        fillMode: Image.PreserveAspectCrop
        // Decode at the screen size, wide enough to cover a 16:9 crop.
        asynchronous: backdrop.asynchronous
        cache: true
        sourceSize.width: Math.max(width, height * 16 / 9) * Screen.devicePixelRatio
    }
}
