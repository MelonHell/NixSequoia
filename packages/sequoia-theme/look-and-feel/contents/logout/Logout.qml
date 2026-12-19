import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.plasma.private.sessions

import "session" as Sequoia

Item {
    id: root
    focus: true

    signal logoutRequested()
    signal haltRequested()
    signal suspendRequested(int spdMethod)
    signal rebootRequested()
    signal lockScreenRequested()
    signal cancelRequested()

    readonly property bool ru: Qt.locale().name.startsWith("ru")
    readonly property int requestedType: typeof sdtype !== "undefined" ? Number(sdtype) : 0
    property int remainingSeconds: 30

    SessionManagement {
        id: session
    }

    function performDefault(): void {
        if (requestedType === 1 && session.canReboot) {
            rebootRequested()
        } else if (requestedType === 2 && session.canShutdown) {
            haltRequested()
        } else if (session.canLogout) {
            logoutRequested()
        } else {
            cancelRequested()
        }
    }

    function headingText(): string {
        if (requestedType === 1) return ru ? "Перезагрузить компьютер?" : "Restart this computer?"
        if (requestedType === 2) return ru ? "Выключить компьютер?" : "Shut down this computer?"
        return ru ? "Завершить сеанс?" : "Log out of your session?"
    }

    function countdownText(): string {
        if (requestedType === 1) {
            return ru
                ? "Перезагрузка начнётся автоматически через " + remainingSeconds + " с"
                : "Restarting automatically in " + remainingSeconds + " s"
        }
        if (requestedType === 2) {
            return ru
                ? "Выключение начнётся автоматически через " + remainingSeconds + " с"
                : "Shutting down automatically in " + remainingSeconds + " s"
        }
        return ru
            ? "Выход из сеанса через " + remainingSeconds + " с"
            : "Logging out automatically in " + remainingSeconds + " s"
    }

    Timer {
        id: countdown
        interval: 1000
        repeat: true
        running: true
        onTriggered: {
            if (root.remainingSeconds <= 1) {
                stop()
                root.performDefault()
            } else {
                root.remainingSeconds -= 1
            }
        }
    }

    Keys.onEscapePressed: root.cancelRequested()
    Keys.onReturnPressed: root.performDefault()
    Keys.onEnterPressed: root.performDefault()

    Sequoia.SessionBackdrop {
        id: backdrop
        anchors.fill: parent
    }

    Rectangle {
        anchors.fill: parent
        color: "#66000000"
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.cancelRequested()
    }

    Sequoia.SessionClock {
        backdrop: backdrop
    }

    component ActionButton: Item {
        id: btn
        required property string label
        required property string glyphPath
        property bool primary: false
        signal triggered()

        implicitWidth: 108
        implicitHeight: 92

        Rectangle {
            id: surface
            anchors.fill: parent
            radius: 12
            color: btn.primary
                ? (area.pressed ? "#cc0058d0" : area.containsMouse ? "#ee007aff" : "#dd0066d6")
                : (area.pressed ? "#44ffffff" : area.containsMouse ? "#2effffff" : "#1cffffff")
            border.width: 1
            border.color: btn.primary ? "#66ffffff" : "#2effffff"

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 10

                Shape {
                    Layout.alignment: Qt.AlignHCenter
                    width: 24
                    height: 24
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: "transparent"
                        strokeWidth: 0
                        fillColor: Sequoia.SessionStyle.colors.foreground
                        fillRule: ShapePath.WindingFill
                        PathSvg { path: btn.glyphPath }
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: btn.label
                    color: Sequoia.SessionStyle.colors.foreground
                    font.family: Sequoia.SessionStyle.fonts.text
                    font.pixelSize: Sequoia.SessionStyle.metrics.type.body
                    font.weight: btn.primary ? Font.DemiBold : Font.Medium
                }
            }
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: countdown.stop()
            onClicked: btn.triggered()
        }
    }

    Rectangle {
        id: dialog
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, Math.max(400, dialogContent.implicitWidth + 48))
        height: dialogContent.implicitHeight + 44
        radius: Sequoia.SessionStyle.metrics.popupRadius
        color: "#cc22242a"
        border.width: 1
        border.color: "#33ffffff"

        MouseArea { anchors.fill: parent }

        ColumnLayout {
            id: dialogContent
            anchors.centerIn: parent
            spacing: 18

            ColumnLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 4

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.headingText()
                    color: Sequoia.SessionStyle.colors.foreground
                    font.family: Sequoia.SessionStyle.fonts.display
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: countdown.running
                    text: root.countdownText()
                    color: Sequoia.SessionStyle.colors.loginHint
                    font.family: Sequoia.SessionStyle.fonts.text
                    font.pixelSize: Sequoia.SessionStyle.metrics.type.supporting
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 12

                ActionButton {
                    visible: session.canSuspend
                    label: root.ru ? "Сон" : "Sleep"
                    glyphPath: "M 16.94,15.05 C 12.20,15.05 9.17,12.10 9.17,7.28 C 9.17,6.15 9.41,4.82 9.74,4.07 C 9.84,3.85 9.87,3.68 9.87,3.56 C 9.87,3.29 9.67,3.00 9.29,3.00 C 9.16,3.00 8.93,3.03 8.71,3.12 C 5.35,4.47 3.09,7.96 3.09,11.66 C 3.09,16.81 7.28,21.00 12.43,21.00 C 16.30,21.00 19.57,18.67 20.78,15.67 C 20.87,15.42 20.91,15.19 20.91,15.07 C 20.91,14.70 20.62,14.47 20.34,14.47 C 20.18,14.47 20.04,14.51 19.83,14.58 C 19.14,14.81 18.14,15.05 16.94,15.05 Z"
                    onTriggered: root.suspendRequested(1)
                }

                ActionButton {
                    visible: session.canReboot
                    primary: root.requestedType === 1
                    label: root.ru ? "Перезагрузить" : "Restart"
                    glyphPath: "M 4.29,13.69 C 4.29,17.94 7.74,21.40 12.00,21.40 C 16.26,21.40 19.71,17.94 19.71,13.69 C 19.71,13.16 19.35,12.81 18.84,12.81 C 18.35,12.81 18.02,13.16 18.02,13.68 C 18.02,17.01 15.33,19.70 12.00,19.70 C 8.67,19.70 5.98,17.01 5.98,13.68 C 5.98,10.35 8.67,7.66 12.00,7.66 C 12.55,7.66 13.06,7.69 13.49,7.79 L 11.16,10.10 C 11.00,10.25 10.92,10.45 10.92,10.67 C 10.92,11.14 11.28,11.51 11.74,11.51 C 12.00,11.51 12.18,11.42 12.33,11.28 L 15.88,7.70 C 16.06,7.52 16.15,7.32 16.15,7.07 C 16.15,6.85 16.05,6.63 15.88,6.46 L 12.34,2.85 C 12.19,2.69 11.99,2.60 11.74,2.60 C 11.28,2.60 10.92,2.98 10.92,3.45 C 10.92,3.68 11.01,3.88 11.15,4.03 L 13.24,6.10 C 12.87,6.02 12.44,5.98 12.00,5.98 C 7.74,5.98 4.29,9.42 4.29,13.69 Z"
                    onTriggered: root.rebootRequested()
                }

                ActionButton {
                    visible: session.canShutdown
                    primary: root.requestedType === 2
                    label: root.ru ? "Выключить" : "Shut Down"
                    glyphPath: "M 12.00,21.40 C 17.04,21.40 21.14,17.31 21.14,12.27 C 21.14,9.53 19.95,7.24 18.29,5.68 C 17.39,4.80 16.12,6.02 17.04,6.95 C 18.46,8.28 19.33,10.16 19.33,12.27 C 19.33,16.32 16.05,19.61 12.00,19.61 C 7.94,19.61 4.67,16.32 4.67,12.27 C 4.67,10.15 5.55,8.28 6.96,6.94 C 7.89,6.00 6.63,4.82 5.71,5.69 C 4.04,7.21 2.86,9.60 2.86,12.27 C 2.86,17.31 6.96,21.40 12.00,21.40 Z M 12.00,12.29 C 12.54,12.29 12.90,11.91 12.90,11.34 L 12.90,3.56 C 12.90,2.99 12.54,2.60 12.00,2.60 C 11.46,2.60 11.10,2.99 11.10,3.56 L 11.10,11.34 C 11.10,11.91 11.46,12.29 12.00,12.29 Z"
                    onTriggered: root.haltRequested()
                }

                ActionButton {
                    visible: session.canLogout
                    primary: root.requestedType === 0
                    label: root.ru ? "Выйти" : "Log Out"
                    glyphPath: "M 4.86,20.22 L 12.95,20.22 C 14.58,20.22 15.42,19.37 15.42,17.73 L 15.42,6.27 C 15.42,4.64 14.58,3.78 12.95,3.78 L 4.86,3.78 C 3.24,3.78 2.40,4.64 2.40,6.27 L 2.40,17.73 C 2.40,19.37 3.24,20.22 4.86,20.22 Z M 3.89,17.64 L 3.89,6.36 C 3.89,5.66 4.25,5.27 4.99,5.27 L 12.83,5.27 C 13.56,5.27 13.93,5.66 13.93,6.36 L 13.93,17.64 C 13.93,18.34 13.56,18.73 12.83,18.73 L 4.99,18.73 C 4.25,18.73 3.89,18.34 3.89,17.64 Z M 9.80,14.13 L 19.48,14.13 C 20.64,14.13 21.60,13.17 21.60,12.00 C 21.60,10.82 20.64,9.86 19.48,9.86 L 9.80,9.86 C 8.64,9.86 7.67,10.82 7.67,12.00 C 7.67,13.17 8.64,14.13 9.80,14.13 Z M 9.11,12.00 C 9.11,12.38 9.42,12.70 9.80,12.70 L 17.42,12.70 L 18.54,12.64 L 18.06,13.04 L 16.90,14.12 C 16.77,14.25 16.70,14.42 16.70,14.59 C 16.70,14.94 16.95,15.23 17.31,15.23 C 17.49,15.23 17.62,15.15 17.75,15.02 L 20.16,12.53 C 20.33,12.35 20.40,12.18 20.40,12.00 C 20.40,11.81 20.33,11.64 20.16,11.46 L 17.75,8.97 C 17.62,8.84 17.49,8.76 17.31,8.76 C 16.95,8.76 16.70,9.04 16.70,9.39 C 16.70,9.56 16.77,9.74 16.90,9.86 L 18.06,10.95 L 18.54,11.35 L 17.42,11.29 L 9.80,11.29 C 9.42,11.29 9.11,11.61 9.11,12.00 Z"
                    onTriggered: root.logoutRequested()
                }
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                width: cancelLabel.implicitWidth + 36
                height: 30
                radius: height / 2
                color: cancelArea.pressed ? "#3effffff" : cancelArea.containsMouse ? "#28ffffff" : "#18ffffff"
                border.width: 1
                border.color: "#2bffffff"

                Text {
                    id: cancelLabel
                    anchors.centerIn: parent
                    text: root.ru ? "Отмена" : "Cancel"
                    color: Sequoia.SessionStyle.colors.foreground
                    font.family: Sequoia.SessionStyle.fonts.text
                    font.pixelSize: Sequoia.SessionStyle.metrics.type.body
                    font.weight: Font.Medium
                }

                MouseArea {
                    id: cancelArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.cancelRequested()
                }
            }
        }
    }
}
