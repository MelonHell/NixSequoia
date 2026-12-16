import QtQuick
import QtQuick.Controls.Basic as Controls

Controls.MenuItem {
    id: row
    property string shortcutText: ""
    // Outside a menu nothing sets highlighted: the row lights up on hover and keyboard focus by itself.
    property bool standalone: false
    readonly property bool selected: (highlighted || (standalone && (hovered || visualFocus))) && enabled
    readonly property color ink: !enabled ? Theme.palette.text.tertiaryLabel
        : selected ? Theme.palette.selection.foreground : Theme.palette.text.label
    readonly property int markColumnWidth: 21
    readonly property int trailingPadding: 12
    readonly property int suffixReserve: 18
    // A hidden entry takes no room in the menu.
    height: visible ? implicitHeight : 0
    implicitHeight: Theme.size.menuRow
    implicitWidth: leftPadding + caption.implicitWidth + rightPadding + (suffix.visible ? suffix.implicitWidth + suffixReserve : 0)
    leftPadding: markColumnWidth
    rightPadding: trailingPadding
    verticalPadding: 0
    font: Theme.fontOf(Theme.type.body, Theme.type.weight.medium)
    arrow: null
    indicator: null
    Accessible.name: text
    contentItem: Item {
        Text {
            id: caption
            anchors { left: parent.left; right: suffix.left; rightMargin: suffix.visible ? 12 : 0; verticalCenter: parent.verticalCenter }
            text: row.text
            textFormat: Text.PlainText
            font: row.font
            color: row.ink
            elide: Text.ElideRight
        }
        Text {
            id: suffix
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: row.subMenu ? "›" : row.shortcutText
            textFormat: Text.PlainText
            visible: text.length > 0
            font: row.font
            color: row.ink
            opacity: row.selected ? 1 : 0.72
        }
    }
    background: Rectangle {
        radius: Theme.metrics.controlRadius
        color: row.selected ? Theme.palette.selection.activeBackground : "transparent"
        Text {
            width: row.leftPadding
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: row.checked ? "✓" : ""
            color: row.ink
            font: row.font
        }
    }
}
