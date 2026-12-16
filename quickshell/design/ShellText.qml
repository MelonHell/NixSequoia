import QtQuick

Text {
    enum Role { Body, Supporting, Caption, Section, Heading }

    property int role: ShellText.Body

    textFormat: Text.PlainText
    font.family: Theme.type.family
    font.pixelSize: role === ShellText.Supporting ? Theme.type.supporting
        : role === ShellText.Caption ? Theme.type.caption
        : role === ShellText.Heading ? Theme.type.heading : Theme.type.body
    // Section titles and headings share one weight.
    font.weight: role === ShellText.Section || role === ShellText.Heading ? Theme.type.weight.semibold : Qt.application.font.weight
    color: Theme.palette.text.label
}
