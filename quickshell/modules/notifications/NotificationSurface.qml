import qs.design

PopupSurface {
    property bool hovered
    property bool keyboardFocus

    radius: Theme.metrics.notificationCardRadius
    border.color: keyboardFocus ? Theme.palette.control.accent
        : hovered ? Theme.palette.state.strongBorder : Theme.palette.state.border
}
