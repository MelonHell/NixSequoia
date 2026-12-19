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
    implicitWidth: leftPadding + caption.implicitWidth + rightPadding + (trailingWidth > 0 ? trailingWidth + suffixReserve : 0)
    readonly property real trailingWidth: row.subMenu ? 12 : (suffix.visible ? suffix.implicitWidth : 0)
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
            anchors { left: parent.left; right: row.subMenu ? subArrow.left : suffix.left; rightMargin: row.trailingWidth > 0 ? 12 : 0; verticalCenter: parent.verticalCenter }
            text: row.text
            textFormat: Text.PlainText
            font: row.font
            color: row.ink
            elide: Text.ElideRight
        }
        StatusSymbol {
            id: subArrow
            visible: !!row.subMenu
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            symbol: "chevronRight"
            scale: 0.72
            color: row.ink
            opacity: row.selected ? 1 : 0.72
        }
        Text {
            id: suffix
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: row.subMenu ? "" : row.shortcutText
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
        StatusSymbol {
            visible: row.checked
            x: Math.round((row.leftPadding - width) / 2)
            anchors.verticalCenter: parent.verticalCenter
            symbol: "checkmark"
            scale: 0.72
            color: row.ink
        }
    }
}
