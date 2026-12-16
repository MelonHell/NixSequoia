import QtQuick
import QtQuick.Controls.Basic as Controls

// A list row lit by hover, press and keyboard focus; marked rows get a check in the left padding.
Controls.ItemDelegate {
    id: delegate
    property bool marked: false
    property string toolTip
    property int cornerRadius: Theme.metrics.controlRadius

    ShellToolTip { visible: delegate.hovered && delegate.toolTip.length > 0; text: delegate.toolTip }
    background: ControlBackground {
        radius: delegate.cornerRadius
        pressed: delegate.down
        hovered: delegate.hovered
        focused: delegate.visualFocus
        Text {
            width: delegate.leftPadding
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: delegate.marked ? "✓" : ""
            font: delegate.font
            color: Theme.palette.text.label
        }
    }
}
