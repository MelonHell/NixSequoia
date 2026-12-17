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

        contentItem: RowLayout {
            spacing: 6

            Caption { visible: text.length > 0; text: indicators.layoutLabel }

            Shape {
                Layout.preferredWidth: 16
                Layout.preferredHeight: 10

                ShapePath {
                    strokeColor: indicators.foreground
                    strokeWidth: 1
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathSvg {
                        path: "M1.75 0.75 H14.25 Q15.25 0.75 15.25 1.75 V8.25 Q15.25 9.25 14.25 9.25 H1.75 Q0.75 9.25 0.75 8.25 V1.75 Q0.75 0.75 1.75 0.75 Z M3.5 3 h0.6 m2.5 0 h0.6 m2.5 0 h0.6 m2.5 0 h0.6 M3.5 5 h0.6 m2.5 0 h0.6 m2.5 0 h0.6 m2.5 0 h0.6 M5 7 h6"
                    }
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
                Layout.preferredWidth: 25
                Layout.preferredHeight: 12

                Rectangle {
                    width: 22
                    height: 12
                    radius: 2.5
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.alpha(indicators.foreground, Theme.metrics.statusIndicators.batteryOutlineOpacity)

                    Rectangle {
                        x: 2
                        y: 2
                        width: (parent.width - 4) * Math.max(0, Math.min(100, indicators.batteryPercent)) / 100
                        height: parent.height - 4
                        radius: 1
                        color: indicators.batteryCharging ? Theme.palette.system.green
                            : indicators.batteryLow ? Theme.palette.system.red : indicators.foreground
                    }
                }

                Shape {
                    visible: indicators.batteryCharging
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: -1.5
                    width: 8
                    height: 10
                    ShapePath {
                        strokeColor: indicators.foreground
                        strokeWidth: 1.2
                        fillColor: indicators.foreground
                        joinStyle: ShapePath.RoundJoin
                        PathSvg { path: "M 4.8,0.8 L 1.8,5.4 H 4.2 L 3.2,9.2 L 6.4,4.5 H 4 Z" }
                    }
                }

                Rectangle {
                    x: 23
                    y: 4
                    width: 2
                    height: 4
                    radius: 1
                    color: Qt.alpha(indicators.foreground, Theme.metrics.statusIndicators.batteryOutlineOpacity)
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

            Shape {
                anchors.centerIn: parent
                width: 16
                height: 12
                visible: indicators.networkKind === "wifi"

                component Arc: ShapePath {
                    required property int threshold
                    strokeColor: indicators.networkLevel === -1 || indicators.networkLevel >= threshold
                        ? indicators.foreground : Qt.alpha(indicators.foreground, Theme.metrics.statusIndicators.networkInactiveOpacity)
                    strokeWidth: 1.5
                    capStyle: ShapePath.RoundCap
                    fillColor: "transparent"
                }

                Arc { threshold: 4; PathSvg { path: "M0.9 4.1 Q8 -2.2 15.1 4.1" } }
                Arc { threshold: 3; PathSvg { path: "M3.5 6.5 Q8 2.5 12.5 6.5" } }
                Arc { threshold: 2; PathSvg { path: "M5.9 8.8 Q8 7 10.1 8.8" } }
                Arc { threshold: 1; PathSvg { path: "M7.9 11 h0.2" } }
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
