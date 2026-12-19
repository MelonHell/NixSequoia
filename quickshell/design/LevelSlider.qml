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
    property string symbol: ""
    property string accessibleName: title
    signal moved(real value)
    signal iconClicked()
    spacing: 4

    ShellText {
        id: caption
        visible: text.length > 0
        Layout.fillWidth: true
        elide: Text.ElideRight
        role: ShellText.Section
        color: level.enabled ? Theme.palette.text.label : Theme.palette.text.tertiaryLabel
    }

    Controls.Slider {
        id: slider
        Layout.fillWidth: true
        implicitHeight: 22
        horizontalPadding: 0
        Accessible.name: level.accessibleName
        onMoved: level.moved(value)
        handle: Rectangle {
            x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
            y: slider.topPadding + (slider.availableHeight - height) / 2
            width: 22
            height: 22
            radius: height / 2
            color: Theme.palette.selection.foreground
            border.width: 1
            border.color: Theme.palette.state.strongBorder
            visible: slider.enabled
        }
        background: Rectangle {
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
            height: 22
            radius: height / 2
            color: Theme.palette.control.track
            opacity: slider.enabled ? 1 : 0.5
            border.width: 1
            border.color: slider.visualFocus ? Theme.palette.control.accent : Theme.palette.state.border

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(height, slider.visualPosition * (parent.width - height) + height)
                height: parent.height
                radius: height / 2
                color: Theme.palette.selection.foreground
            }

            StatusSymbol {
                visible: level.symbol.length > 0
                anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
                symbol: level.symbol
                scale: 0.78
                color: Theme.palette.surface.content
                opacity: 0.72
            }
        }
    }
}
