import QtQuick
import QtQuick.Layouts
import Quickshell
import Sequoia.Launcher
import qs.design
import qs.i18n
import qs.services

Scope {
    id: root
    property ShellScreen targetScreen: null
    property bool open: false
    property int sessionId: 0

    readonly property string displaySummary: {
        const screens = ScreenService.connectedScreens || []
        if (!screens.length) return ""
        return screens.map(s => Math.round(s.width) + " × " + Math.round(s.height)).join("\n")
    }

    function openOn(target: ShellScreen): void {
        const chosen = target ?? ScreenService.activeScreen ?? ScreenService.connectedScreens[0] ?? null
        if (!chosen) return
        PopupFocus.forget()
        targetScreen = chosen
        SystemInfo.refresh()
        const id = ++sessionId
        if (open) {
            open = false
            Qt.callLater(() => {
                if (root.sessionId === id && root.targetScreen)
                    root.open = true
            })
        } else {
            open = true
        }
    }

    function close(): void {
        ++sessionId
        open = false
        targetScreen = null
    }

    function closeIfCurrent(id: int): void {
        if (root.sessionId === id)
            root.close()
    }

    Connections {
        target: ScreenService
        function onConnectedScreensChanged() {
            if (root.open && !ScreenService.connectedScreens.includes(root.targetScreen))
                root.close()
        }
    }

    LazyLoader {
        active: root.open

        FloatingWindow {
            id: about
            readonly property int windowSession: root.sessionId

            visible: true
            screen: root.targetScreen
            color: Theme.palette.surface.toolbar
            title: I18n.strings.aboutComputer
            implicitWidth: 284
            implicitHeight: Math.max(280, Math.ceil(content.implicitHeight) + 32)
            minimumSize: Qt.size(implicitWidth, implicitHeight)
            maximumSize: Qt.size(implicitWidth, implicitHeight)

            function requestClose(): void {
                const sid = about.windowSession
                Qt.callLater(() => root.closeIfCurrent(sid))
            }

            onClosed: requestClose()
            Component.onCompleted: sheet.forceActiveFocus()

            Shortcut {
                sequence: "Escape"
                enabled: about.visible
                onActivated: about.requestClose()
            }

            Item {
                id: sheet
                focus: true
                anchors.fill: parent

                Keys.onEscapePressed: about.requestClose()

                // Allow dragging the window by its background in addition to the native titlebar.
                MouseArea {
                    anchors.fill: parent
                    onPressed: about.startSystemMove()
                }

                ColumnLayout {
                    id: content
                    anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 12; leftMargin: 20; rightMargin: 20 }
                    spacing: Theme.space.m

                    // Minimalist vector hardware illustration (MacBook on laptops, Studio Display on desktops).
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 136
                        Layout.preferredHeight: 92

                        // Laptop lid / Monitor frame
                        Rectangle {
                            id: displayBody
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 4
                            width: SystemInfo.chassis === "laptop" ? 112 : 122
                            height: SystemInfo.chassis === "laptop" ? 72 : 76
                            radius: Theme.radius.row
                            color: Theme.palette.surface.content
                            border.width: 1
                            border.color: Theme.palette.state.strongBorder

                            Rectangle {
                                anchors { fill: parent; margins: 4 }
                                radius: Theme.radius.tiny
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: Theme.palette.system.cyan }
                                    GradientStop { position: 1.0; color: Theme.palette.control.accentFill }
                                }
                            }
                        }

                        // Laptop base
                        Rectangle {
                            visible: SystemInfo.chassis === "laptop"
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: displayBody.y + displayBody.height - 1
                            width: 132
                            height: 6
                            radius: Theme.radius.tiny
                            color: Theme.palette.system.gray
                            border.width: 1
                            border.color: Theme.palette.state.strongBorder
                        }

                        // Desktop stand neck + foot
                        Rectangle {
                            visible: SystemInfo.chassis !== "laptop"
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: displayBody.y + displayBody.height
                            width: 24
                            height: 10
                            color: Theme.palette.system.gray
                        }
                        Rectangle {
                            visible: SystemInfo.chassis !== "laptop"
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: displayBody.y + displayBody.height + 9
                            width: 52
                            height: 3
                            radius: Theme.radius.tiny
                            color: Theme.palette.system.gray
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Theme.space.xxs

                        ShellText {
                            Layout.fillWidth: true
                            text: SystemInfo.deviceName || I18n.strings.aboutComputer
                            font: Theme.fontOf(Theme.type.heading, Theme.type.weight.bold)
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.Wrap
                        }

                        ShellText {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: SystemInfo.subtitle
                            role: ShellText.Supporting
                            color: Theme.palette.text.secondaryLabel
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.space.xs
                        columns: 2
                        columnSpacing: Theme.space.m
                        rowSpacing: Theme.space.s

                        component SpecKey: ShellText {
                            Layout.alignment: Qt.AlignRight | Qt.AlignTop
                            Layout.preferredWidth: 84
                            horizontalAlignment: Text.AlignRight
                            role: ShellText.Supporting
                            font.weight: Theme.type.weight.semibold
                        }
                        component SpecVal: ShellText {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignLeft | Qt.AlignTop
                            role: ShellText.Supporting
                            color: Theme.palette.text.secondaryLabel
                            wrapMode: Text.Wrap
                        }

                        SpecKey { visible: !!SystemInfo.cpu; text: I18n.strings.aboutProcessor }
                        SpecVal { visible: !!SystemInfo.cpu; text: SystemInfo.cpu }

                        SpecKey { visible: !!SystemInfo.gpu; text: I18n.strings.aboutGraphics }
                        SpecVal { visible: !!SystemInfo.gpu; text: SystemInfo.gpu }

                        SpecKey { visible: !!SystemInfo.memory; text: I18n.strings.aboutMemory }
                        SpecVal { visible: !!SystemInfo.memory; text: SystemInfo.memory }

                        SpecKey { visible: !!root.displaySummary; text: I18n.strings.aboutDisplay }
                        SpecVal { visible: !!root.displaySummary; text: root.displaySummary }

                        SpecKey { visible: !!SystemInfo.os; text: I18n.strings.aboutSystem }
                        SpecVal { visible: !!SystemInfo.os; text: SystemInfo.os }

                        SpecKey { visible: !!SystemInfo.kernel; text: I18n.strings.aboutKernel }
                        SpecVal { visible: !!SystemInfo.kernel; text: SystemInfo.kernel }
                    }

                    ShellButton {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: Theme.space.s
                        text: I18n.strings.aboutMoreInfo
                        leftPadding: 14
                        rightPadding: 14
                        height: 26
                        fill: Theme.materials.floatingControlFill
                        onClicked: {
                            about.requestClose()
                            ApplicationLauncher.launch("org.kde.kinfocenter")
                        }
                    }

                    ShellText {
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.space.xs
                        text: "NixSequoia · KDE Plasma"
                        role: ShellText.Caption
                        color: Theme.palette.text.tertiaryLabel
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }
        }
    }
}
