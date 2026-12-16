import QtQuick
import QtQuick.Layouts
import qs.design
import qs.i18n
import qs.services

PopoverButton {
    id: button

    readonly property var captures: [
        { symbol: "microphone", text: I18n.strings.captureMicrophone, names: CaptureActivity.details.microphone },
        { symbol: "camera", text: I18n.strings.captureCamera, names: CaptureActivity.details.camera },
        { symbol: "screenCapture", text: I18n.strings.captureScreen, names: CaptureActivity.details.screen }
    ].filter(capture => capture.names.length > 0)

    // The button keeps its widest icon row while the popover is open, so the popover does not slide as captures end.
    property real heldIconWidth: 0

    text: captures.length ? captures.map(capture => capture.text).join(", ") : I18n.strings.captureEnded
    visible: CaptureActivity.active || selected

    contentItem: Item {
        implicitWidth: Math.max(button.heldIconWidth, icons.implicitWidth)
        Row {
            id: icons
            anchors.centerIn: parent
            spacing: 4
            onImplicitWidthChanged: if (button.selected) button.heldIconWidth = Math.max(button.heldIconWidth, implicitWidth)

            Repeater {
                model: button.captures
                StatusSymbol {
                    required property var modelData
                    symbol: modelData.symbol
                }
            }
        }
    }

    popover: StatusPopover {
        id: popup
        preferredWidth: 264
        onAboutToShow: button.heldIconWidth = icons.implicitWidth
        onClosed: button.heldIconWidth = 0

        contentItem: ColumnLayout {
            spacing: 8

            Repeater {
                model: button.captures
                RowLayout {
                    required property var modelData
                    readonly property string apps: modelData.names.filter(Boolean).join(", ")
                    Layout.fillWidth: true
                    spacing: 8

                    StatusSymbol {
                        symbol: modelData.symbol
                        Layout.alignment: Qt.AlignTop
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        ShellText {
                            Layout.fillWidth: true
                            text: modelData.text
                            role: ShellText.Section
                            wrapMode: Text.Wrap
                        }

                        ShellText {
                            Layout.fillWidth: true
                            visible: !!apps
                            text: apps
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            ShellText {
                Layout.fillWidth: true
                visible: !CaptureActivity.active
                text: I18n.strings.captureEnded
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
            }
        }
    }
}
