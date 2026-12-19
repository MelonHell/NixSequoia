import QtQuick
import QtQuick.Controls.Basic as Controls

// A button that draws its own fill under the shared hover, press and focus states.
Controls.Button {
    id: button
    property color fill: "transparent"
    property real cornerRadius: Theme.metrics.controlRadius

    font: Theme.fontOf(Theme.type.body, Theme.type.weight.medium)

    background: ControlBackground {
        radius: button.cornerRadius
        color: button.fill
        hovered: button.hovered
        pressed: button.down
        focused: button.visualFocus
    }
}
