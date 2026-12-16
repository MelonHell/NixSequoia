import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts

Controls.Button {
    id: row

    property string detail: ""
    property string actionLabel: ""
    property bool selected: false

    Layout.fillWidth: true
    padding: 8
    hoverEnabled: true
    Accessible.name: [text, detail, actionLabel].filter(Boolean).join(", ")

    contentItem: RowLayout {
        spacing: 8

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            ShellText {
                Layout.fillWidth: true
                text: row.text
                elide: Text.ElideRight
                font.weight: row.selected ? Theme.type.weight.semibold : Font.Normal
            }

            ShellText {
                Layout.fillWidth: true
                visible: text.length > 0
                text: row.detail
                elide: Text.ElideRight
                role: ShellText.Caption
                color: Theme.palette.text.secondaryLabel
            }
        }

        ShellText {
            visible: text.length > 0
            text: row.actionLabel
            role: ShellText.Supporting
            color: row.enabled ? Theme.palette.text.label : Theme.palette.text.tertiaryLabel
        }
    }

    background: ControlBackground {
        radius: Theme.radius.row
        color: row.selected ? Theme.palette.selection.inactiveBackground : "transparent"
        hovered: row.enabled && row.hovered
        pressed: row.down
        focused: row.visualFocus
    }
}
