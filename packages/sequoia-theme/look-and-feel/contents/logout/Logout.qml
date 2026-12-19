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
    // Plasma sdtype: 0 = logout / default, 1 = reboot, 2 = shutdown, 3 = all/power button
    readonly property int requestedType: typeof sdtype !== "undefined" ? Number(sdtype) : 3
    readonly property bool powerButtonMode: requestedType === 3
    property int remainingSeconds: 60

    SessionManagement {
        id: session
    }

    function performDefault(): void {
        if (requestedType === 1 && session.canReboot) {
            rebootRequested()
        } else if ((requestedType === 2 || powerButtonMode) && session.canShutdown) {
            haltRequested()
        } else if (session.canLogout) {
            logoutRequested()
        } else {
            cancelRequested()
        }
    }

    function headingText(): string {
        if (requestedType === 1) {
            return ru
                ? "Вы действительно хотите перезагрузить компьютер?"
                : "Are you sure you want to restart your computer now?"
        }
        if (requestedType === 2 || powerButtonMode) {
            return ru
                ? "Вы действительно хотите выключить компьютер?"
                : "Are you sure you want to shut down your computer now?"
        }
        return ru
            ? "Вы действительно хотите завершить все приложения и выполнить выход?"
            : "Are you sure you want to quit all applications and log out now?"
    }

    function countdownText(): string {
        if (requestedType === 1) {
            return ru
                ? "Если не производить никаких действий, компьютер автоматически перезагрузится через " + remainingSeconds + " с."
                : "If you do nothing, the computer will restart automatically in " + remainingSeconds + " seconds."
        }
        if (requestedType === 2 || powerButtonMode) {
            return ru
                ? "Если не производить никаких действий, компьютер автоматически выключится через " + remainingSeconds + " с."
                : "If you do nothing, the computer will shut down automatically in " + remainingSeconds + " seconds."
        }
        return ru
            ? "Если не производить никаких действий, сеанс завершится автоматически через " + remainingSeconds + " с."
            : "If you do nothing, you will be logged out automatically in " + remainingSeconds + " seconds."
    }

    Timer {
        id: countdown
        interval: 1000
        repeat: true
        running: !root.powerButtonMode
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

    MouseArea {
        anchors.fill: parent
        onClicked: root.cancelRequested()
    }

    component DialogButton: Rectangle {
        id: btn
        required property string label
        property bool primary: false
        signal triggered()

        implicitWidth: Math.max(82, textItem.implicitWidth + 28)
        implicitHeight: 26
        radius: 6
        color: primary
            ? (area.pressed ? "#0066d6" : area.containsMouse ? "#1a8cff" : "#0a84ff")
            : (area.pressed ? "#4dffffff" : area.containsMouse ? "#38ffffff" : "#26ffffff")
        border.width: primary ? 0 : 1
        border.color: "#22ffffff"

        Text {
            id: textItem
            anchors.centerIn: parent
            text: btn.label
            color: Sequoia.SessionStyle.colors.foreground
            font.family: Sequoia.SessionStyle.fonts.text
            font.pixelSize: Sequoia.SessionStyle.metrics.type.body
            font.weight: btn.primary ? Font.DemiBold : Font.Medium
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.triggered()
        }
    }

    Rectangle {
        id: dialog
        width: root.powerButtonMode ? Math.max(460, body.implicitWidth + 44) : 417
        height: Math.max(142, Math.ceil(body.implicitHeight) + 38)
        x: Math.round((parent.width - width) / 2)
        y: Math.round(parent.height * 0.25)
        radius: 12
        color: "#e624262c"
        border.width: 1
        border.color: "#33ffffff"

        MouseArea { anchors.fill: parent }

        RowLayout {
            id: body
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                leftMargin: 22
                rightMargin: 20
                topMargin: 20
            }
            spacing: 18

            Rectangle {
                Layout.alignment: Qt.AlignTop
                Layout.topMargin: 2
                Layout.preferredWidth: 56
                Layout.preferredHeight: 56
                radius: height / 2
                color: "#8e8e93"

                Shape {
                    visible: root.requestedType === 1
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Sequoia.SessionStyle.colors.foreground
                        strokeWidth: 2
                        fillColor: "transparent"
                        joinStyle: ShapePath.RoundJoin
                        PathSvg { path: "M 34.5,17 L 18.5,28 L 34.5,39 Z" }
                    }
                }

                Shape {
                    visible: root.requestedType === 2 || root.powerButtonMode
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Sequoia.SessionStyle.colors.foreground
                        strokeWidth: 2
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathSvg { path: "M 28,14 L 28,28 M 20.5,18.2 A 13,13 0 1,0 35.5,18.2" }
                    }
                }

                Shape {
                    visible: root.requestedType === 0
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: "transparent"
                        strokeWidth: 0
                        fillColor: Sequoia.SessionStyle.colors.foreground
                        fillRule: ShapePath.WindingFill
                        PathSvg {
                            path: "M 28,12.5 A 7.8,7.8 0 1,0 28,28.1 A 7.8,7.8 0 1,0 28,12.5 Z "
                                + "M 10.6,44.5 C 12.2,35.2 18.8,31.5 28,31.5 C 37.2,31.5 43.8,35.2 45.4,44.5 A 24,24 0 0,1 10.6,44.5 Z"
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: root.headingText()
                    color: Sequoia.SessionStyle.colors.foreground
                    font.family: Sequoia.SessionStyle.fonts.text
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    wrapMode: Text.Wrap
                }

                Text {
                    Layout.fillWidth: true
                    visible: !root.powerButtonMode
                    text: root.countdownText()
                    color: Sequoia.SessionStyle.colors.loginHint
                    font.family: Sequoia.SessionStyle.fonts.text
                    font.pixelSize: Sequoia.SessionStyle.metrics.type.supporting
                    wrapMode: Text.Wrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    spacing: 8

                    DialogButton {
                        visible: root.powerButtonMode && session.canReboot
                        label: root.ru ? "Перезагрузить" : "Restart"
                        onTriggered: root.rebootRequested()
                    }

                    DialogButton {
                        visible: root.powerButtonMode && session.canSuspend
                        label: root.ru ? "Режим сна" : "Sleep"
                        onTriggered: root.suspendRequested(1)
                    }

                    Item { Layout.fillWidth: true }

                    DialogButton {
                        label: root.ru ? "Отменить" : "Cancel"
                        onTriggered: root.cancelRequested()
                    }

                    DialogButton {
                        visible: root.requestedType === 1 && session.canReboot
                        primary: true
                        label: root.ru ? "Перезагрузить" : "Restart"
                        onTriggered: root.rebootRequested()
                    }

                    DialogButton {
                        visible: (root.requestedType === 2 || root.powerButtonMode) && session.canShutdown
                        primary: true
                        label: root.ru ? "Выключить" : "Shut Down"
                        onTriggered: root.haltRequested()
                    }

                    DialogButton {
                        visible: root.requestedType === 0 && session.canLogout
                        primary: true
                        label: root.ru ? "Завершить сеанс" : "Log Out"
                        onTriggered: root.logoutRequested()
                    }
                }
            }
        }
    }
}
