import qs.design

PopupSurface {
    property bool hovered
    property bool keyboardFocus
    property bool critical

    radius: Theme.metrics.notificationCardRadius
    border.width: critical ? 2 : 1
    border.color: keyboardFocus ? Theme.palette.control.accent
        : critical ? Theme.palette.system.red
        : hovered ? Theme.palette.state.strongBorder : Theme.palette.state.border
}
