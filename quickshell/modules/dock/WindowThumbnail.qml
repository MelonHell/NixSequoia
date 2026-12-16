import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.pipewire as PipeWire
import qs.services

Item {
    id: thumbnail
    required property string uuid
    required property var icon
    property bool emblem: false
    property bool capture: false
    readonly property string captureId: capture ? uuid.replace(/[{}]/g, "") : ""

    Loader {
        id: stream
        active: !!thumbnail.captureId
        sourceComponent: Component {
            QtObject {
                id: subscription
                property string idInUse: ""
                property var request: null
                function update() {
                    if (request) ThumbnailRequests.release(idInUse)
                    idInUse = thumbnail.captureId
                    request = idInUse ? ThumbnailRequests.acquire(idInUse) : null
                }
                property Connections changes: Connections {
                    target: thumbnail
                    function onCaptureIdChanged() { if (thumbnail.captureId) subscription.update() }
                }
                Component.onCompleted: update()
                // A reload can destroy the service before the thumbnail.
                Component.onDestruction: {
                    if (request && ThumbnailRequests) ThumbnailRequests.release(idInUse)
                }
            }
        }
    }
    PipeWire.PipeWireSourceItem {
        id: picture
        anchors.fill: parent
        objectSerial: stream.item?.request?.objectSerial ?? 0
    }
    Kirigami.Icon {
        visible: !picture.ready || thumbnail.emblem
        width: picture.ready ? parent.width * 0.46 : (thumbnail.emblem ? parent.width : Math.min(46, parent.width))
        height: width
        roundToIconSize: !thumbnail.emblem
        x: picture.ready ? parent.width - width : (parent.width - width) / 2
        y: picture.ready ? parent.height - height : (parent.height - height) / 2
        source: thumbnail.icon
    }
}
