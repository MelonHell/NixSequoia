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
            implicitWidth: Math.max(26, Math.ceil(layoutPillText.implicitWidth) + 6)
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
                    width: 11
                    height: 11
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Theme.palette.surface.content
                        strokeWidth: 2.0
                        fillColor: "transparent"
                        joinStyle: ShapePath.RoundJoin
                        PathSvg { path: "M 2.24,6.07 C 2.24,6.25 2.39,6.39 2.58,6.39 L 5.18,6.39 L 3.81,10.05 C 3.63,10.54 4.13,10.80 4.46,10.41 L 8.64,5.24 C 8.71,5.13 8.76,5.04 8.76,4.93 C 8.76,4.75 8.62,4.61 8.42,4.61 L 5.82,4.61 L 7.19,0.95 C 7.37,0.46 6.86,0.20 6.54,0.59 L 2.36,5.76 C 2.29,5.87 2.24,5.96 2.24,6.07 Z" }
                    }
                    ShapePath {
                        strokeColor: "transparent"
                        strokeWidth: 0
                        fillColor: indicators.foreground
                        fillRule: ShapePath.WindingFill
                        PathSvg { path: "M 2.24,6.07 C 2.24,6.25 2.39,6.39 2.58,6.39 L 5.18,6.39 L 3.81,10.05 C 3.63,10.54 4.13,10.80 4.46,10.41 L 8.64,5.24 C 8.71,5.13 8.76,5.04 8.76,4.93 C 8.76,4.75 8.62,4.61 8.42,4.61 L 5.82,4.61 L 7.19,0.95 C 7.37,0.46 6.86,0.20 6.54,0.59 L 2.36,5.76 C 2.29,5.87 2.24,5.96 2.24,6.07 Z" }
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
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: "transparent"
                    strokeWidth: 0
                    fillColor: indicators.foreground
                    fillRule: ShapePath.WindingFill
                    PathSvg {
                        path: indicators.networkKind === "wired"
                            ? "M 2.51,5.26 C 4.08,6.97 6.31,7.96 8.67,7.95 C 10.55,7.95 12.35,7.31 13.79,6.14 L 13.38,5.33 C 12.07,6.46 10.42,7.08 8.67,7.08 C 6.41,7.09 4.32,6.09 2.92,4.36 Z M 1.82,8.89 C 5.15,11.75 9.93,12.28 13.78,10.25 L 13.75,9.26 C 10.03,11.47 5.24,10.93 2.04,7.92 Z M 5.00,13.28 L 6.03,13.52 C 5.57,12.45 5.33,11.31 5.31,10.14 C 5.17,7.00 6.54,4.02 8.98,2.06 L 8.07,1.69 C 5.65,3.81 4.31,6.91 4.45,10.15 C 4.46,11.21 4.65,12.27 5.00,13.28 Z M 9.25,13.92 L 10.06,13.56 C 8.85,11.88 8.19,9.88 8.19,7.79 C 8.19,5.82 8.77,3.93 9.86,2.33 L 9.01,2.03 C 7.91,3.74 7.33,5.74 7.33,7.79 C 7.33,10.01 7.99,12.13 9.25,13.92 Z M 12.98,11.56 L 13.56,10.90 C 11.40,9.69 10.06,7.43 10.03,4.94 C 10.03,4.04 10.18,3.16 10.51,2.33 L 9.68,2.10 C 9.33,3.00 9.16,3.95 9.17,4.94 C 9.19,7.68 10.64,10.17 12.98,11.56 Z M 5.26,7.88 C 5.83,7.88 6.31,7.41 6.31,6.82 C 6.31,6.25 5.83,5.77 5.26,5.77 C 4.68,5.77 4.21,6.25 4.21,6.82 C 4.21,7.41 4.68,7.88 5.26,7.88 Z M 10.16,8.41 C 10.74,8.41 11.20,7.94 11.20,7.36 C 11.20,6.79 10.74,6.32 10.16,6.32 C 9.58,6.32 9.12,6.79 9.12,7.36 C 9.12,7.94 9.58,8.41 10.16,8.41 Z M 8.26,12.04 C 8.84,12.04 9.30,11.58 9.30,10.99 C 9.30,10.41 8.84,9.94 8.26,9.94 C 7.67,9.94 7.20,10.41 7.20,10.99 C 7.20,11.58 7.67,12.04 8.26,12.04 Z M 8.00,14.60 C 11.64,14.60 14.60,11.65 14.60,8.00 C 14.60,4.35 11.64,1.40 8.00,1.40 C 4.36,1.40 1.40,4.35 1.40,8.00 C 1.40,11.65 4.36,14.60 8.00,14.60 Z M 8.00,13.58 C 4.92,13.58 2.43,11.08 2.43,8.00 C 2.43,4.92 4.92,2.42 8.00,2.42 C 11.07,2.42 13.57,4.92 13.57,8.00 C 13.57,11.08 11.07,13.58 8.00,13.58 Z"
                            : "M 1.93,8.17 C 2.06,8.30 2.26,8.30 2.38,8.16 C 3.87,6.59 5.82,5.77 8.00,5.77 C 10.19,5.77 12.15,6.59 13.63,8.17 C 13.75,8.29 13.94,8.29 14.07,8.16 L 14.91,7.32 C 15.03,7.20 15.02,7.04 14.93,6.93 C 13.49,5.15 10.79,3.87 8.00,3.87 C 5.21,3.87 2.51,5.15 1.07,6.93 C 0.97,7.04 0.98,7.20 1.09,7.32 Z M 4.44,10.67 C 4.58,10.81 4.77,10.79 4.91,10.65 C 5.64,9.85 6.81,9.29 8.00,9.29 C 9.20,9.29 10.37,9.86 11.12,10.67 C 11.24,10.81 11.42,10.80 11.56,10.67 L 12.50,9.75 C 12.61,9.64 12.62,9.48 12.53,9.36 C 11.59,8.24 9.88,7.41 8.00,7.41 C 6.12,7.41 4.41,8.24 3.47,9.36 C 3.37,9.48 3.38,9.63 3.50,9.75 Z M 8.00,14.00 C 8.15,14.00 8.27,13.93 8.51,13.70 L 9.99,12.28 C 10.09,12.18 10.12,12.01 10.02,11.89 C 9.60,11.36 8.84,10.93 8.00,10.93 C 7.13,10.93 6.36,11.38 5.95,11.94 C 5.88,12.05 5.91,12.18 6.02,12.28 L 7.49,13.70 C 7.73,13.93 7.86,14.00 8.00,14.00 Z M 12.55,13.93 C 13.03,14.41 13.80,14.40 14.28,13.92 C 14.74,13.44 14.74,12.68 14.27,12.21 L 4.13,2.07 C 3.65,1.60 2.87,1.59 2.40,2.07 C 1.93,2.54 1.93,3.33 2.41,3.79 Z M 13.07,13.41 C 13.26,13.59 13.57,13.59 13.75,13.41 C 13.93,13.22 13.93,12.92 13.75,12.73 L 3.61,2.60 C 3.42,2.41 3.11,2.41 2.93,2.60 C 2.74,2.78 2.74,3.10 2.93,3.27 Z"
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
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: "transparent"
                    strokeWidth: 0
                    fillColor: indicators.foreground
                    fillRule: ShapePath.WindingFill
                    PathSvg { path: "M 8.00,14.60 C 11.54,14.60 14.41,11.73 14.41,8.19 C 14.41,6.32 13.61,4.72 12.48,3.63 C 11.78,2.93 10.76,3.86 11.48,4.61 C 12.42,5.52 13.00,6.78 13.00,8.19 C 13.00,10.96 10.76,13.19 8.00,13.19 C 5.23,13.19 3.00,10.96 3.00,8.19 C 3.00,6.77 3.58,5.51 4.52,4.61 C 5.25,3.85 4.23,2.95 3.52,3.64 C 2.38,4.71 1.59,6.35 1.59,8.19 C 1.59,11.73 4.46,14.60 8.00,14.60 Z M 8.00,8.27 C 8.44,8.27 8.73,7.96 8.73,7.50 L 8.73,2.17 C 8.73,1.71 8.44,1.40 8.00,1.40 C 7.56,1.40 7.27,1.71 7.27,2.17 L 7.27,7.50 C 7.27,7.96 7.56,8.27 8.00,8.27 Z" }
                }
            }
        }
    }
}
