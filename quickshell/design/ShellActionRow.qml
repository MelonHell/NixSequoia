import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts

Controls.Button {
    id: row

    property string detail: ""
    property string actionLabel: ""
    property bool selected: false
    property string leadingSymbol: ""
    property bool leadingActive: selected
    property string trailingSymbol: ""

    Layout.fillWidth: true
    padding: 7
    hoverEnabled: true
    Accessible.name: [text, detail, actionLabel].filter(Boolean).join(", ")

    contentItem: RowLayout {
        spacing: 8

        Rectangle {
            visible: row.leadingSymbol.length > 0
            Layout.preferredWidth: 26
            Layout.preferredHeight: 26
            radius: height / 2
            color: row.leadingActive ? Theme.palette.control.accent : Theme.materials.floatingControlFill

            StatusSymbol {
                anchors.centerIn: parent
                symbol: row.leadingSymbol
                scale: 0.82
                color: row.leadingActive ? Theme.palette.selection.foreground : Theme.palette.text.label
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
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

        StatusSymbol {
            visible: row.trailingSymbol.length > 0
            symbol: row.trailingSymbol
            scale: 0.78
            color: Theme.palette.text.secondaryLabel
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
