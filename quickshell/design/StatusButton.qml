import QtQuick
import QtQuick.Controls.Basic as Controls
import Quickshell.Widgets
import qs.design

Controls.ToolButton {
    id: button
    property string symbol
    property string imageSource
    property bool selected
    height: Theme.metrics.menuBarHeight
    hoverEnabled: true
    horizontalPadding: 7
    verticalPadding: 0
    font: Theme.fontOf(Theme.type.body, Theme.type.weight.medium)
    implicitWidth: contentItem.implicitWidth + horizontalPadding * 2
    Accessible.name: text
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    contentItem: Item {
        implicitWidth: button.imageSource || button.symbol ? 17 : label.implicitWidth
        Text {
            id: label
            anchors.horizontalCenter: parent.horizontalCenter
            y: Theme.menuBarBaseline - baselineOffset
            visible: !button.imageSource && !button.symbol
            text: button.text
            textFormat: Text.PlainText
            font: button.font
            color: Theme.palette.text.label
        }
        IconImage { anchors.centerIn: parent; visible: !!button.imageSource; implicitSize: 16; source: button.imageSource }
        StatusSymbol { anchors.centerIn: parent; visible: !!button.symbol; symbol: button.symbol }
    }
    background: BarButtonBackground {
        active: button.selected || button.visualFocus
    }
}
