import QtQuick
import qs.design

Rectangle {
    property bool active: false
    radius: Theme.metrics.controlRadius
    color: active ? Theme.palette.state.pressed : "transparent"
}
