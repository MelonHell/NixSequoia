import QtQuick
import QtQuick.Controls.Basic as Controls

// A modal question with an accept and a reject button; the host places it and listens to accepted().
Controls.Dialog {
    id: dialog
    property string message
    property string acceptText
    property string rejectText

    implicitWidth: 340
    popupType: Controls.Popup.Window
    padding: 14
    palette: Theme.controls
    font.family: Theme.type.family
    font.pixelSize: Theme.type.body
    background: PopupSurface { dense: true }
    // The window title already carries the question.
    header: null
    contentItem: ShellText {
        text: dialog.message
        wrapMode: Text.Wrap
    }
    footer: Controls.DialogButtonBox {
        background: null
        spacing: Theme.space.m
        alignment: Qt.AlignRight
        CapsuleButton {
            text: dialog.acceptText
            Controls.DialogButtonBox.buttonRole: Controls.DialogButtonBox.AcceptRole
        }
        CapsuleButton {
            text: dialog.rejectText
            Controls.DialogButtonBox.buttonRole: Controls.DialogButtonBox.RejectRole
        }
    }
}
