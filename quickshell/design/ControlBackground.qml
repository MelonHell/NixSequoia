import QtQuick

Rectangle {
    id: background
    property bool hovered: false
    property bool pressed: false
    property bool focused: false

    radius: Theme.metrics.controlRadius
    color: "transparent"

    // Subtle top specular bevel on filled push buttons, matching macOS UI Kit.
    Rectangle {
        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 1; rightMargin: 1; topMargin: 1 }
        height: 1
        radius: height / 2
        visible: background.color.a > 0.01
        color: Theme.scheme.dark ? Theme.palette.state.separator : Theme.palette.state.border
    }

    Rectangle {
        anchors.fill: parent
        radius: background.radius
        color: background.pressed ? Theme.palette.state.pressed
            : background.hovered ? Theme.palette.state.hover : "transparent"
        border.width: background.color.a > 0.01 ? 1 : 0
        border.color: background.hovered || background.pressed ? Theme.palette.state.strongBorder : Theme.palette.state.border
    }

    // Soft macOS focus halo around the control contour.
    Rectangle {
        anchors { fill: parent; margins: -1 }
        radius: background.radius + 1
        color: "transparent"
        border.width: Theme.focus.ringWidth
        border.color: background.focused ? Qt.alpha(Theme.focus.ringColor, 0.65) : "transparent"
    }
}
