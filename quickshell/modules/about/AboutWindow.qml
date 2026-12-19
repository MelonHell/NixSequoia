import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Sequoia.Launcher
import Sequoia.Material
import qs.design
import qs.i18n
import qs.services

FloatingWindow {
    id: about
    property ShellScreen targetScreen: null

    visible: false
    color: "transparent"
    title: I18n.strings.aboutComputer
    implicitWidth: 284
    implicitHeight: Math.max(300, Math.ceil(content.implicitHeight) + 52)
    minimumSize: Qt.size(implicitWidth, implicitHeight)
    maximumSize: Qt.size(implicitWidth, implicitHeight)
    BackgroundEffect.blurRegion: visible ? sheet.blurRegion : null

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
        screen = chosen
        SystemInfo.refresh()
        if (minimized) minimized = false
        visible = true
        sheet.forceActiveFocus()
    }

    function close(): void {
        visible = false
        targetScreen = null
    }

    onClosed: targetScreen = null

    Connections {
        target: ScreenService
        function onConnectedScreensChanged() {
            if (about.visible && !ScreenService.connectedScreens.includes(about.targetScreen))
                about.close()
        }
    }

    Shortcut {
        sequence: "Escape"
        enabled: about.visible
        onActivated: about.close()
    }

    GlassSurface {
        id: sheet
        focus: true
        anchors.fill: parent
        windowOrigin: Qt.point(0, 0)

        Keys.onEscapePressed: about.close()

        // Drag anywhere on the window chrome/background to move like a real Sequoia window.
        MouseArea {
            anchors.fill: parent
            onPressed: about.startSystemMove()
        }

        // Traffic light window buttons on the right, matching desktop ButtonsOnRight = "IAX" (Minimize, Maximize, Close).
        Row {
            id: windowControls
            anchors { right: parent.right; top: parent.top; rightMargin: 12; topMargin: 12 }
            spacing: 8
            z: 2

            HoverHandler { id: controlsHover }

            Rectangle {
                width: 12
                height: 12
                radius: height / 2
                color: Theme.palette.system.yellow

                StatusSymbol {
                    anchors.centerIn: parent
                    visible: controlsHover.hovered
                    symbol: "minimize"
                    scale: 0.55
                    color: Theme.palette.surface.content
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: about.minimized = true }
            }

            Rectangle {
                width: 12
                height: 12
                radius: height / 2
                color: Theme.palette.state.strongBorder
            }

            Rectangle {
                width: 12
                height: 12
                radius: height / 2
                color: Theme.palette.system.red

                StatusSymbol {
                    anchors.centerIn: parent
                    visible: controlsHover.hovered
                    symbol: "close"
                    scale: 0.55
                    color: Theme.palette.surface.content
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: about.close() }
            }
        }

        ColumnLayout {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 36; leftMargin: 20; rightMargin: 20 }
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

                SpecKey { visible: !!about.displaySummary; text: I18n.strings.aboutDisplay }
                SpecVal { visible: !!about.displaySummary; text: about.displaySummary }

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
                    about.close()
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
