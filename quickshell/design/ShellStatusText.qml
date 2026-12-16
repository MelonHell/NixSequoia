import QtQuick
import QtQuick.Layouts

ShellText {
    Layout.fillWidth: true
    visible: text.length > 0
    role: ShellText.Supporting
    color: Theme.palette.text.secondaryLabel
    wrapMode: Text.Wrap
}
