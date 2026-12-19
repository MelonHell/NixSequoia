pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import QtQuick.Shapes

RowLayout {
    id: indicators

    property string layoutLabel
    property string layoutDescription
    // Accessible names come from the host: this file is also loaded by the session, which has no catalogs.
    property string layoutAccessibleName: layoutDescription
    property string batteryAccessibleName: batteryPercent + " %"
    property bool layoutVisible: layoutLabel.length > 0
    property int batteryPercent: -1
    property bool batteryCharging: false
    property bool batteryLow: false
    property string networkKind
    property string networkLabel
    property int networkLevel: -1
    property bool powerVisible: false
    property string powerLabel
    property color foreground: Theme.palette.text.label
    property color highlight: Theme.palette.state.pressed
    property int buttonHeight: Theme.size.bar
    property int buttonPadding: 0
    property bool highlightOnHover: true
    property bool layoutSelected: false
    property bool batterySelected: false
    property bool networkSelected: false
    property bool layoutInteractive: true
    property bool batteryInteractive: true
    property bool networkInteractive: true
    readonly property alias networkButton: network

    signal layoutRequested(Item button)
    signal batteryRequested(Item button)
    signal networkRequested(Item button)
    signal powerRequested(Item button)

    component Indicator: Controls.ToolButton {
        id: indicator

        property bool selected

        Layout.preferredHeight: indicators.buttonHeight
        hoverEnabled: true
        horizontalPadding: indicators.buttonPadding
        verticalPadding: 0
        Accessible.name: text

        background: Rectangle {
            radius: Theme.radius.control
            color: indicator.selected || indicator.visualFocus || (indicators.highlightOnHover && indicator.hovered)
                ? indicators.highlight : "transparent"
        }
        Keys.onReturnPressed: clicked()
        Keys.onEnterPressed: clicked()
    }

    component Caption: Text {
        textFormat: Text.PlainText
        font.family: Theme.type.family
        font.pixelSize: Theme.type.body
        font.weight: Font.Medium
        color: indicators.foreground
    }

    Indicator {
        id: keyboard

        visible: indicators.layoutVisible
        enabled: indicators.layoutInteractive
        text: indicators.layoutAccessibleName
        selected: indicators.layoutSelected
        onClicked: indicators.layoutRequested(keyboard)

        contentItem: Item {
            implicitWidth: Math.max(22, layoutPillText.implicitWidth + 8)
            implicitHeight: 15

            Rectangle {
                anchors.centerIn: parent
                width: parent.implicitWidth
                height: 15
                radius: 3
                color: indicators.foreground

                Text {
                    id: layoutPillText
                    anchors.centerIn: parent
                    text: indicators.layoutLabel
                    textFormat: Text.PlainText
                    font.family: Theme.type.family
                    font.pixelSize: Theme.type.caption
                    font.weight: Font.Bold
                    color: Theme.palette.surface.content
                }
            }
        }
    }

    Indicator {
        id: battery

        visible: indicators.batteryPercent >= 0
        enabled: indicators.batteryInteractive
        text: indicators.batteryAccessibleName
        selected: indicators.batterySelected
        onClicked: indicators.batteryRequested(battery)

        contentItem: RowLayout {
            spacing: 5

            Caption { text: indicators.batteryPercent + " %" }

            Item {
                Layout.preferredWidth: 26
                Layout.preferredHeight: 12

                // Exact macOS UI Kit Battery shell: 23x12 r=3, 1px outline, 2px fill inset, semicircular D-cap.
                Rectangle {
                    width: 23
                    height: 12
                    radius: 3
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.alpha(indicators.foreground, Theme.metrics.statusIndicators.batteryOutlineOpacity)

                    Rectangle {
                        x: 2
                        y: 2
                        width: (parent.width - 4) * Math.max(0, Math.min(100, indicators.batteryPercent)) / 100
                        height: parent.height - 4
                        radius: 1.2
                        color: indicators.batteryLow && !indicators.batteryCharging
                            ? Theme.palette.system.red : indicators.foreground
                    }
                }

                Shape {
                    visible: indicators.batteryCharging
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: -1.5
                    width: 10
                    height: 12
                    ShapePath {
                        strokeColor: Theme.palette.surface.content
                        strokeWidth: 2.2
                        fillColor: "transparent"
                        joinStyle: ShapePath.RoundJoin
                        PathSvg { path: "M 5.8,0.8 L 2.2,6.2 H 5.0 L 3.8,11.2 L 7.8,5.4 H 5.0 Z" }
                    }
                    ShapePath {
                        strokeColor: "transparent"
                        strokeWidth: 0
                        fillColor: indicators.foreground
                        PathSvg { path: "M 5.8,0.8 L 2.2,6.2 H 5.0 L 3.8,11.2 L 7.8,5.4 H 5.0 Z" }
                    }
                }

                Shape {
                    x: 24
                    y: 3.4
                    width: 2
                    height: 5.2
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: "transparent"
                        strokeWidth: 0
                        fillColor: Qt.alpha(indicators.foreground, Theme.metrics.statusIndicators.batteryOutlineOpacity)
                        PathSvg { path: "M 0,0 A 2.6,2.6 0 0 1 0,5.2 Z" }
                    }
                }
            }
        }
    }

    Indicator {
        id: network

        visible: indicators.networkKind.length > 0
        enabled: indicators.networkInteractive
        text: indicators.networkLabel
        selected: indicators.networkSelected
        onClicked: indicators.networkRequested(network)

        contentItem: Item {
            implicitWidth: 16
            implicitHeight: 16

            // Exact concentric circular Wi-Fi arcs clipped to 90° cone + solid center dot (macOS UI Kit).
            Shape {
                anchors.centerIn: parent
                width: 16
                height: 13
                visible: indicators.networkKind === "wifi"
                preferredRendererType: Shape.CurveRenderer

                component Arc: ShapePath {
                    required property int threshold
                    strokeColor: indicators.networkLevel === -1 || indicators.networkLevel >= threshold
                        ? indicators.foreground : Qt.alpha(indicators.foreground, Theme.metrics.statusIndicators.networkInactiveOpacity)
                    strokeWidth: 1.7
                    capStyle: ShapePath.RoundCap
                    fillColor: "transparent"
                }

                Arc { threshold: 4; PathSvg { path: "M 1.4,4.8 A 9.3,9.3 0 0 1 14.6,4.8" } }
                Arc { threshold: 3; PathSvg { path: "M 3.7,7.1 A 6.1,6.1 0 0 1 12.3,7.1" } }
                Arc { threshold: 2; PathSvg { path: "M 5.9,9.3 A 3.0,3.0 0 0 1 10.1,9.3" } }
                ShapePath {
                    strokeColor: "transparent"
                    strokeWidth: 0
                    fillColor: indicators.networkLevel === -1 || indicators.networkLevel >= 1
                        ? indicators.foreground : Qt.alpha(indicators.foreground, Theme.metrics.statusIndicators.networkInactiveOpacity)
                    PathSvg { path: "M 8.0,10.2 A 1.25,1.25 0 1 0 8.0,12.7 A 1.25,1.25 0 1 0 8.0,10.2 Z" }
                }
            }

            Shape {
                anchors.centerIn: parent
                width: 16
                height: 16
                visible: indicators.networkKind !== "wifi"

                ShapePath {
                    strokeColor: indicators.foreground
                    strokeWidth: 1.5
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    fillColor: "transparent"
                    PathSvg {
                        path: indicators.networkKind === "wired" ? "M 2,2.5 H 14 V 10 H 2 Z M 8,10 V 13 M 5,13 H 11"
                            : "M 1.2,5 Q 5,1.8 9,2.8 M 4,8 Q 5.5,6.7 6.8,6.5 M 7.9,13 h 0.1 M 2,1.5 L 14,14"
                    }
                }
            }
        }
    }

    Indicator {
        id: power

        visible: indicators.powerVisible
        text: indicators.powerLabel
        onClicked: indicators.powerRequested(power)

        contentItem: Item {
            implicitWidth: 16
            implicitHeight: 16

            Shape {
                anchors.centerIn: parent
                width: 16
                height: 16

                ShapePath {
                    strokeColor: indicators.foreground
                    strokeWidth: 1.5
                    capStyle: ShapePath.RoundCap
                    fillColor: "transparent"
                    PathSvg { path: "M 8,1.1 V 7 M 4.1,3.9 A 5.8,5.8 0 1 0 11.9,3.9" }
                }
            }
        }
    }
}
