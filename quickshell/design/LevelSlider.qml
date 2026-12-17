import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts

ColumnLayout {
    id: level
    property alias title: caption.text
    property alias value: slider.value
    property alias minimum: slider.from
    property alias maximum: slider.to
    property alias stepSize: slider.stepSize
    property string accessibleName: title
    signal moved(real value)
    spacing: 3
    ShellText {
        id: caption
        Layout.fillWidth: true
        elide: Text.ElideRight
        role: ShellText.Section
        color: level.enabled ? Theme.palette.text.label : Theme.palette.text.tertiaryLabel
    }
    Controls.Slider {
        id: slider
        Layout.fillWidth: true
        implicitHeight: 21
        horizontalPadding: 0
        Accessible.name: level.accessibleName
        onMoved: level.moved(value)
        handle: null
        background: Rectangle {
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
            height: 17
            radius: height / 2
            color: Theme.palette.control.track
            opacity: slider.enabled ? 1 : 0.5
            border.color: slider.visualFocus ? Theme.palette.control.accent : "transparent"
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: slider.visualPosition * parent.width
                height: parent.height
                radius: Math.min(width, height) / 2
                color: Theme.palette.text.document
            }
        }
    }
}
