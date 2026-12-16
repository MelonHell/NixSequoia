import QtQuick
import QtQuick.Controls.Basic as Controls

// The tooltip of a control inside a popup or a window: above the parent, tail on its centre.
Controls.ToolTip {
    id: tip
    delay: Theme.delay.tooltip
    padding: 8
    bottomPadding: padding + Theme.size.tail
    contentItem: ShellText {
        text: tip.text
        role: ShellText.Supporting
        horizontalAlignment: Text.AlignHCenter
    }
    background: Callout {
        tailX: (tip.parent?.width ?? 0) / 2 - tip.x
        shadow: true
    }
}
