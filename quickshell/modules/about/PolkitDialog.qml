import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import org.kde.kirigami as Kirigami
import qs.design
import qs.i18n
import qs.services

Scope {
    id: root

    readonly property ShellScreen targetScreen: ScreenService.activeScreen ?? ScreenService.connectedScreens[0] ?? null

    LazyLoader {
        active: PolkitService.active && root.targetScreen !== null

        ShellWindow {
            id: overlay
            screen: root.targetScreen
            layer: WlrLayer.Overlay
            keyboardFocus: WlrKeyboardFocus.Exclusive
            exclusiveZone: -1
            namespace: "sequoia-polkit-dialog"
            anchors { top: true; bottom: true; left: true; right: true }
            BackgroundEffect.blurRegion: card.blurRegion

            Component.onCompleted: {
                passwordInput.forceActiveFocus()
                enterAnim.start()
            }

            Connections {
                target: PolkitService
                function onRejected() {
                    passwordInput.text = ""
                    shakeAnim.restart()
                    passwordInput.forceActiveFocus()
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: PolkitService.cancel()
            }

            Item {
                id: container
                width: 400
                height: Math.max(198, Math.ceil(content.implicitHeight) + 38)
                x: Math.round((overlay.width - width) / 2)
                y: Math.round(overlay.height * 0.24)
                opacity: 0
                scale: 0.96

                transform: Translate { id: shakeOffset; x: 0 }

                ParallelAnimation {
                    id: enterAnim
                    NumberAnimation { target: container; property: "opacity"; to: 1; duration: Theme.motion.quick; easing.type: Easing.OutCubic }
                    NumberAnimation { target: container; property: "scale"; to: 1; duration: Theme.motion.quick; easing.type: Easing.OutCubic }
                }

                SequentialAnimation {
                    id: shakeAnim
                    NumberAnimation { target: shakeOffset; property: "x"; to: -10; duration: Theme.motion.instant; easing.type: Easing.OutQuad }
                    NumberAnimation { target: shakeOffset; property: "x"; to: 10; duration: Theme.motion.instant; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: shakeOffset; property: "x"; to: -6; duration: Theme.motion.instant; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: shakeOffset; property: "x"; to: 0; duration: Theme.motion.instant; easing.type: Easing.OutQuad }
                }

                RectangularShadow {
                    anchors.fill: card
                    radius: Theme.metrics.popupRadius
                    blur: 32
                    spread: 2
                    offset.y: 12
                    color: Theme.materials.dock.badgeShadow
                }

                GlassSurface {
                    id: card
                    anchors.fill: parent
                    windowOrigin: Qt.point(container.x, container.y)
                }

                MouseArea { anchors.fill: parent }

                RowLayout {
                    id: content
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        leftMargin: 22
                        rightMargin: 20
                        topMargin: 20
                    }
                    spacing: 18

                    // Authentic macOS SecurityAgent padlock emblem (or app icon + lock badge)
                    Item {
                        Layout.alignment: Qt.AlignTop
                        Layout.topMargin: 2
                        Layout.preferredWidth: 56
                        Layout.preferredHeight: 56

                        Rectangle {
                            anchors.fill: parent
                            radius: height / 2
                            color: Theme.palette.system.gray
                            visible: PolkitService.iconName.length === 0

                            Shape {
                                anchors.centerIn: parent
                                width: 32
                                height: 32
                                preferredRendererType: Shape.CurveRenderer
                                ShapePath {
                                    strokeColor: Theme.palette.selection.foreground
                                    strokeWidth: 2
                                    fillColor: "transparent"
                                    capStyle: ShapePath.RoundCap
                                    joinStyle: ShapePath.RoundJoin
                                    PathSvg {
                                        path: "M 10.5,14.5 L 10.5,10.5 A 5.5,5.5 0 0,1 21.5,10.5 L 21.5,14.5 M 8.5,14.5 L 23.5,14.5 Q 25.5,14.5 25.5,16.5 L 25.5,24.5 Q 25.5,26.5 23.5,26.5 L 8.5,26.5 Q 6.5,26.5 6.5,24.5 L 6.5,16.5 Q 6.5,14.5 8.5,14.5 Z"
                                    }
                                }
                            }
                        }

                        Kirigami.Icon {
                            anchors.fill: parent
                            visible: PolkitService.iconName.length > 0
                            source: PolkitService.iconName
                            roundToIconSize: false
                            animated: false
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.space.m

                        ShellText {
                            Layout.fillWidth: true
                            text: PolkitService.message || I18n.strings.polkitDefaultMessage
                            font: Theme.fontOf(Theme.type.title, Theme.type.weight.bold)
                            wrapMode: Text.Wrap
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: Theme.space.xs
                            columns: 2
                            columnSpacing: Theme.space.m
                            rowSpacing: Theme.space.m

                            ShellText {
                                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                                text: I18n.strings.polkitUser
                                role: ShellText.Supporting
                                color: Theme.palette.text.secondaryLabel
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 26
                                radius: Theme.radius.field
                                color: Theme.materials.floatingControlFill
                                border.width: 1
                                border.color: Theme.palette.state.strongBorder

                                ShellText {
                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        verticalCenter: parent.verticalCenter
                                        leftMargin: 10
                                        rightMargin: 10
                                    }
                                    text: PolkitService.selectedIdentity.fullName || PolkitService.selectedIdentity.name
                                    elide: Text.ElideRight
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    visible: PolkitService.identities.length > 1 && !PolkitService.busy
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        PolkitService.selectedIdentityIndex =
                                            (PolkitService.selectedIdentityIndex + 1) % PolkitService.identities.length
                                        passwordInput.forceActiveFocus()
                                    }
                                }
                            }

                            ShellText {
                                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                                text: I18n.strings.polkitPassword
                                role: ShellText.Supporting
                                color: Theme.palette.text.secondaryLabel
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 26
                                radius: Theme.radius.field
                                color: Theme.materials.floatingInputTint
                                border.width: passwordInput.activeFocus ? Theme.focus.ringWidth : 1
                                border.color: passwordInput.activeFocus
                                    ? Theme.palette.control.accent
                                    : Theme.palette.state.strongBorder

                                TextInput {
                                    id: passwordInput
                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        verticalCenter: parent.verticalCenter
                                        leftMargin: 10
                                        rightMargin: 10
                                    }
                                    echoMode: TextInput.Password
                                    passwordCharacter: "\u25cf"
                                    passwordMaskDelay: 0
                                    color: Theme.palette.text.label
                                    selectionColor: Theme.palette.selection.activeBackground
                                    selectedTextColor: Theme.palette.selection.foreground
                                    font: Theme.fontOf(Theme.type.body, Theme.type.weight.medium)
                                    clip: true
                                    enabled: !PolkitService.busy
                                    Keys.onEscapePressed: PolkitService.cancel()
                                    onAccepted: {
                                        if (!PolkitService.busy && text.length > 0)
                                            PolkitService.submit(text)
                                    }
                                }
                            }
                        }

                        ShellText {
                            Layout.fillWidth: true
                            visible: PolkitService.errorMessage.length > 0
                            text: I18n.strings.polkitWrongPassword
                            role: ShellText.Supporting
                            color: Theme.palette.system.red
                            wrapMode: Text.Wrap
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: Theme.space.s
                            spacing: Theme.space.m

                            Item { Layout.fillWidth: true }

                            ShellButton {
                                text: I18n.strings.cancel
                                implicitWidth: Math.max(82, implicitContentWidth + 28)
                                implicitHeight: 26
                                leftPadding: 14
                                rightPadding: 14
                                fill: Theme.materials.floatingControlFill
                                enabled: !PolkitService.busy
                                onClicked: PolkitService.cancel()
                            }

                            ShellButton {
                                id: okButton
                                text: PolkitService.busy ? I18n.strings.polkitAuthenticating : I18n.strings.polkitAuthenticate
                                implicitWidth: Math.max(96, implicitContentWidth + 28)
                                implicitHeight: 26
                                leftPadding: 14
                                rightPadding: 14
                                fill: Theme.palette.control.accentFill
                                enabled: !PolkitService.busy && passwordInput.text.length > 0
                                opacity: enabled ? 1 : 0.55
                                contentItem: ShellText {
                                    text: okButton.text
                                    font: Theme.fontOf(Theme.type.body, Theme.type.weight.semibold)
                                    color: Theme.palette.selection.foreground
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                onClicked: PolkitService.submit(passwordInput.text)
                            }
                        }
                    }
                }
            }
        }
    }
}
