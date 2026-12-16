import QtQuick
import QtQuick.Controls.Basic as Controls

// A flat button with a StatusSymbol or a text, lit by hover, press and keyboard focus.
Controls.ToolButton {
    id: button
    property string symbol
    padding: 0
    contentItem: Item {
        StatusSymbol { anchors.centerIn: parent; visible: !!button.symbol; symbol: button.symbol; opacity: button.enabled ? 1 : 0.5 }
        Text {
            anchors.centerIn: parent
            visible: !button.symbol
            text: button.text
            textFormat: Text.PlainText
            font: button.font
            color: button.palette.buttonText
        }
    }
    background: ControlBackground {
        hovered: button.hovered
        pressed: button.down
        focused: button.visualFocus
    }
}
