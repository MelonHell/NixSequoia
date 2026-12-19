import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import org.kde.plasma.private.sessions
import qs.design
import qs.i18n
import qs.services

Scope {
    id: root
    property ShellScreen targetScreen: null
    property string action: "shutdown"
    property bool open: false
    property int remainingSeconds: 60

    SessionManagement {
        id: session
    }

    function openOn(target: ShellScreen, requestedAction: string): void {
        const chosen = target ?? ScreenService.activeScreen ?? ScreenService.connectedScreens[0] ?? null
        if (!chosen) return
        PopupFocus.forget()
        targetScreen = chosen
        action = requestedAction || "shutdown"
        remainingSeconds = 60
        open = true
    }

    function close(): void {
        open = false
        targetScreen = null
    }

    function confirm(): void {
        const chosen = action
        close()
        if (chosen === "restart") {
            session.requestReboot(SessionManagement.NoConfirmation)
        } else if (chosen === "shutdown") {
            session.requestShutdown(SessionManagement.NoConfirmation)
        } else if (chosen === "logout") {
            session.requestLogout(SessionManagement.NoConfirmation)
        }
    }

    readonly property string headingText: action === "restart"
        ? I18n.strings.powerRestartTitle
        : action === "logout"
            ? I18n.strings.powerLogOutTitle
            : I18n.strings.powerShutDownTitle

    readonly property string countdownText: action === "restart"
        ? I18n.strings.powerRestartCountdown.arg(remainingSeconds)
        : action === "logout"
            ? I18n.strings.powerLogOutCountdown.arg(remainingSeconds)
            : I18n.strings.powerShutDownCountdown.arg(remainingSeconds)

    readonly property string confirmLabel: action === "restart"
        ? I18n.strings.powerRestartConfirm
        : action === "logout"
            ? I18n.strings.powerLogOutConfirm
            : I18n.strings.powerShutDownConfirm

    Connections {
        target: ScreenService
        function onConnectedScreensChanged() {
            if (root.open && !ScreenService.connectedScreens.includes(root.targetScreen))
                root.close()
        }
    }

    LazyLoader {
        active: root.open

        ShellWindow {
            id: overlay
            screen: root.targetScreen
            layer: WlrLayer.Overlay
            keyboardFocus: WlrKeyboardFocus.Exclusive
            exclusiveZone: -1
            namespace: "sequoia-power-dialog"
            anchors { top: true; bottom: true; left: true; right: true }
            BackgroundEffect.blurRegion: card.blurRegion

            Component.onCompleted: {
                keyCatcher.forceActiveFocus()
                enterAnim.start()
            }

            Timer {
                id: countdown
                interval: Theme.delay.mediaTick
                repeat: true
                running: root.open
                onTriggered: {
                    if (root.remainingSeconds <= 1) {
                        stop()
                        root.confirm()
                    } else {
                        root.remainingSeconds -= 1
                    }
                }
            }

            Item {
                id: keyCatcher
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: root.close()
                Keys.onReturnPressed: root.confirm()
                Keys.onEnterPressed: root.confirm()

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.close()
                }
            }

            Item {
                id: container
                width: 417
                height: Math.max(142, Math.ceil(body.implicitHeight) + 38)
                x: Math.round((overlay.width - width) / 2)
                y: Math.round(overlay.height * 0.25)
                opacity: 0
                scale: 0.96

                ParallelAnimation {
                    id: enterAnim
                    NumberAnimation { target: container; property: "opacity"; to: 1; duration: Theme.motion.quick; easing.type: Easing.OutCubic }
                    NumberAnimation { target: container; property: "scale"; to: 1; duration: Theme.motion.quick; easing.type: Easing.OutCubic }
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

                // Consume clicks inside the dialog so clicking blank dialog area does not dismiss it.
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

                    // Authentic macOS Sequoia 56x56 neutral gray circle with white outline/silhouette glyph.
                    Rectangle {
                        Layout.alignment: Qt.AlignTop
                        Layout.topMargin: 2
                        Layout.preferredWidth: 56
                        Layout.preferredHeight: 56
                        radius: height / 2
                        color: Theme.palette.system.gray
                        clip: true

                        // Restart: left-pointing open triangle
                        Shape {
                            visible: root.action === "restart"
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeColor: Theme.palette.selection.foreground
                                strokeWidth: 2
                                fillColor: "transparent"
                                joinStyle: ShapePath.RoundJoin
                                PathSvg { path: "M 34.5,17 L 18.5,28 L 34.5,39 Z" }
                            }
                        }

                        // Shut Down: open power ring + vertical stem
                        Shape {
                            visible: root.action === "shutdown"
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeColor: Theme.palette.selection.foreground
                                strokeWidth: 2
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                PathSvg { path: "M 28,14 L 28,28 M 20.5,18.2 A 13,13 0 1,0 35.5,18.2" }
                            }
                        }

                        // Log Out: user silhouette inside circle
                        Shape {
                            visible: root.action === "logout"
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeColor: "transparent"
                                strokeWidth: 0
                                fillColor: Theme.palette.selection.foreground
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
                        spacing: Theme.space.m

                        ShellText {
                            Layout.fillWidth: true
                            text: root.headingText
                            font: Theme.fontOf(Theme.type.title, Theme.type.weight.bold)
                            wrapMode: Text.Wrap
                        }

                        ShellText {
                            Layout.fillWidth: true
                            text: root.countdownText
                            role: ShellText.Supporting
                            color: Theme.palette.text.secondaryLabel
                            wrapMode: Text.Wrap
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: Theme.space.s
                            spacing: Theme.space.m

                            Item { Layout.fillWidth: true }

                            ShellButton {
                                id: cancelButton
                                text: I18n.strings.cancel
                                implicitWidth: Math.max(82, implicitContentWidth + 28)
                                implicitHeight: 26
                                leftPadding: 14
                                rightPadding: 14
                                fill: Theme.materials.floatingControlFill
                                onClicked: root.close()
                            }

                            ShellButton {
                                id: confirmButton
                                text: root.confirmLabel
                                implicitWidth: Math.max(92, implicitContentWidth + 28)
                                implicitHeight: 26
                                leftPadding: 14
                                rightPadding: 14
                                fill: Theme.palette.control.accentFill
                                contentItem: ShellText {
                                    text: confirmButton.text
                                    font: Theme.fontOf(Theme.type.body, Theme.type.weight.semibold)
                                    color: Theme.palette.selection.foreground
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                }
                                onClicked: root.confirm()
                            }
                        }
                    }
                }
            }
        }
    }
}
