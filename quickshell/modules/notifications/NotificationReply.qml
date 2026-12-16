import QtQuick
import QtQuick.Layouts
import qs.design
import qs.i18n

// The reply field of a card with its send and cancel buttons. The card decides whether a reply is still allowed.
RowLayout {
    id: reply
    property string placeholderText
    property string submitText
    // The send button may take only part of the row so that the field keeps its width.
    property real submitMaxWidth: Infinity
    readonly property string draft: field.text.trim()
    property alias text: field.text

    signal submitted(string text)
    signal edited(string text)
    signal cancelled()

    spacing: 5
    Keys.onEscapePressed: cancelled()

    function clear(): void { field.clear() }
    function focusField(): void { field.forceActiveFocus(Qt.ShortcutFocusReason) }
    function submit(): void { if (draft) submitted(draft) }

    ShellTextField {
        id: field
        variant: ShellTextField.Inline
        Layout.fillWidth: true
        Layout.minimumWidth: 36
        placeholderText: reply.placeholderText
        Accessible.name: placeholderText
        onTextEdited: reply.edited(text)
        onAccepted: if (!inputMethodComposing) reply.submit()
    }
    CapsuleButton {
        Layout.maximumWidth: reply.submitMaxWidth
        text: reply.submitText
        enabled: !!reply.draft
        onClicked: reply.submit()
    }
    CapsuleButton {
        round: true
        symbol: "close"
        Accessible.name: I18n.strings.cancel
        onClicked: reply.cancelled()
    }
}
