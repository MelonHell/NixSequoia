import QtQuick
import QtQuick.Controls.Basic as Controls

// Sequoia overlay scroller: slim rounded pill thumb that fades gently when idle.
Controls.ScrollBar {
    id: bar
    implicitWidth: vertical ? Theme.size.scrollBar + 4 : 0
    implicitHeight: horizontal ? Theme.size.scrollBar + 4 : 0
    padding: 2
    policy: Controls.ScrollBar.AsNeeded

    background: null
    contentItem: Rectangle {
        implicitWidth: Theme.size.scrollBar
        implicitHeight: Theme.size.scrollBar
        radius: Math.min(width, height) / 2
        color: bar.pressed ? Theme.palette.text.label
            : bar.hovered ? Theme.palette.text.secondaryLabel
            : Theme.palette.control.track
        border.width: 1
        border.color: Theme.palette.state.border
        opacity: bar.size >= 1 ? 0
            : (bar.active || bar.hovered || bar.pressed) ? 1 : 0.35

        Behavior on opacity { NumberAnimation { duration: Theme.motion.standard } }
    }
}
