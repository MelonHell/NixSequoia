import QtQuick

Rectangle {
    id: background
    property bool hovered: false
    property bool pressed: false
    property bool focused: false

    radius: Theme.metrics.controlRadius
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        radius: background.radius
        color: background.pressed ? Theme.palette.state.pressed
            : background.hovered ? Theme.palette.state.hover : "transparent"
        border.width: Theme.focus.ringWidth
        border.color: background.focused ? Theme.focus.ringColor : "transparent"
    }
}
