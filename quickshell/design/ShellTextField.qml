import QtQuick
import QtQuick.Controls.Basic as Controls

// Field: a framed input in a form. Inline: the same frame on a card. Search: bare, large type, no frame.
Controls.TextField {
    id: field
    enum Variant { Field, Inline, Search }
    property int variant: ShellTextField.Field

    selectByMouse: true
    palette: Theme.controls
    color: Theme.palette.text.label
    placeholderTextColor: Theme.palette.text.placeholder
    font.family: Theme.type.family
    font.pixelSize: variant === ShellTextField.Search ? Theme.type.search : Theme.type.body
    implicitHeight: variant === ShellTextField.Inline ? 26 : contentHeight + topPadding + bottomPadding
    leftPadding: variant === ShellTextField.Inline ? 9 : padding + 4
    rightPadding: variant === ShellTextField.Inline ? 9 : padding
    background: Rectangle {
        visible: field.variant !== ShellTextField.Search
        radius: Theme.metrics.controlRadius
        color: field.variant === ShellTextField.Inline ? Theme.materials.floatingInputTint : Theme.palette.surface.content
        border.width: 1
        border.color: field.activeFocus ? Theme.focus.ringColor : Theme.palette.state.border

        // Recessed top edge shadow + bottom rim highlight from macOS UI Kit Textfield/Searchfield.
        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 1; rightMargin: 1; topMargin: 1 }
            height: 1
            visible: !field.activeFocus
            color: Theme.palette.state.border
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 1; rightMargin: 1; bottomMargin: 1 }
            height: 1
            visible: !field.activeFocus && Theme.scheme.dark
            color: Theme.palette.state.separator
        }

        // Translucent macOS outer focus ring.
        Rectangle {
            anchors { fill: parent; margins: -2 }
            radius: parent.radius + 2
            color: "transparent"
            border.width: Theme.focus.ringWidth
            border.color: field.activeFocus ? Qt.alpha(Theme.focus.ringColor, 0.45) : "transparent"
        }
    }
}
