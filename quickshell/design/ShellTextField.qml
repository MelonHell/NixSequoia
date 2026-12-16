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
        radius: Theme.radius.field
        color: field.variant === ShellTextField.Inline ? Theme.materials.floatingInputTint : Theme.palette.surface.content
        border.color: field.activeFocus ? Theme.focus.ringColor : Theme.palette.state.border
    }
}
