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
                        strokeColor: Sequoia.SessionStyle.colors.foreground
                        strokeWidth: 1.8
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin
                        fillColor: "transparent"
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
                    glyphPath: "M 18.5,15.4 A 7.8,7.8 0 0 1 8.6,5.5 A 7.8,7.8 0 1 0 18.5,15.4 Z"
                    onTriggered: root.suspendRequested(1)
                }

                ActionButton {
                    visible: session.canReboot
                    primary: root.requestedType === 1
                    label: root.ru ? "Перезагрузить" : "Restart"
                    glyphPath: "M 19,12 A 7,7 0 1 1 16.9,7 M 19,4.5 V 8.5 H 15"
                    onTriggered: root.rebootRequested()
                }

                ActionButton {
                    visible: session.canShutdown
                    primary: root.requestedType === 2
                    label: root.ru ? "Выключить" : "Shut Down"
                    glyphPath: "M 12,3.5 V 11.5 M 6.8,6.5 A 7.5,7.5 0 1 0 17.2,6.5"
                    onTriggered: root.haltRequested()
                }

                ActionButton {
                    visible: session.canLogout
                    primary: root.requestedType === 0
                    label: root.ru ? "Выйти" : "Log Out"
                    glyphPath: "M 10,4.5 H 5.5 A 1.5,1.5 0 0 0 4,6 V 18 A 1.5,1.5 0 0 0 5.5,19.5 H 10 M 14.5,8 L 19.5,12 L 14.5,16 M 9,12 H 19"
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
