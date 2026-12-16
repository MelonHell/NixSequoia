import QtQuick
import QtQuick.Controls.Basic as Controls
import qs.design

Controls.Button {
    id: button
    property bool round
    property string symbol
    opacity: enabled ? 1 : 0.5
    readonly property int controlHeight: 24
    readonly property int sidePadding: 11
    readonly property int verticalInset: 3
    readonly property int roundGlyphSize: 15
    flat: true
    hoverEnabled: true
    horizontalPadding: round ? 0 : sidePadding
    verticalPadding: verticalInset
    implicitWidth: round ? implicitHeight : contentItem.implicitWidth + 2 * horizontalPadding
    implicitHeight: controlHeight
    font: Theme.fontOf(round ? roundGlyphSize : Theme.type.caption, Theme.type.weight.medium)
    contentItem: Item {
        implicitWidth: button.symbol ? glyph.width : label.implicitWidth
        StatusSymbol {
            id: glyph
            anchors.centerIn: parent
            visible: !!button.symbol
            symbol: button.symbol
        }
        Text {
            id: label
            anchors.fill: parent
            visible: !button.symbol
            text: button.text
            textFormat: Text.PlainText
            color: button.enabled ? Theme.palette.text.label : Theme.palette.text.tertiaryLabel
            font: button.font
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
    background: ControlBackground {
        radius: height / 2
        color: Theme.materials.floatingControlFill
        border.color: Theme.palette.state.border
        pressed: button.down
        hovered: button.hovered
        focused: button.visualFocus
    }
}
