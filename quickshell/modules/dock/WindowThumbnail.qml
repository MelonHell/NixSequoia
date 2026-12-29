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
    readonly property real activeSerial: stream.item?.request?.objectSerial ?? 0
    readonly property bool pictureReady: !!(pictureLoader.item?.ready)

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
    Loader {
        id: pictureLoader
        anchors.fill: parent
        active: thumbnail.capture && thumbnail.activeSerial > 0
        sourceComponent: Component {
            PipeWire.PipeWireSourceItem {
                id: sourceItem
                // Use MemFd frames instead of DMA-BUF: KPipeWire 6.8 registers an EGLImage
                // destruction callback via libepoxy that aborts the process when a PopupWindow
                // tears down its scenegraph without a current EGL context, and its DMA-BUF
                // texture lambda can dereference a reset stream pointer.
                allowDmaBuf: false
                // Work around a KPipeWire quirk where componentComplete() only connects if nodeId
                // was set, ignoring objectSerial assigned during creation before componentComplete().
                function bindSerial(): void {
                    if (thumbnail.activeSerial > 0)
                        sourceItem.objectSerial = thumbnail.activeSerial
                }
                Component.onCompleted: bindSerial()
                Connections {
                    target: thumbnail
                    function onActiveSerialChanged() { sourceItem.bindSerial() }
                }
            }
        }
    }
    Kirigami.Icon {
        visible: !thumbnail.pictureReady || thumbnail.emblem
        width: thumbnail.pictureReady ? parent.width * 0.46 : (thumbnail.emblem ? parent.width : Math.min(46, parent.width))
        height: width
        roundToIconSize: !thumbnail.emblem
        x: thumbnail.pictureReady ? parent.width - width : (parent.width - width) / 2
        y: thumbnail.pictureReady ? parent.height - height : (parent.height - height) / 2
        source: thumbnail.icon
    }
}
