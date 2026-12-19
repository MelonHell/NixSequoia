//@ pragma UseQApplication
//@ pragma RespectSystemStyle
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import org.kde.plasma.workspace.keyboardlayout as Keyboards

import "session" as Sequoia

ShellRoot {
    id: root

    readonly property bool ru: Qt.locale().name.startsWith("ru")
    property var users: []
    property int selectedUserIndex: 0
    property var sessions: []
    property int selectedSessionIndex: 0
    property string activeScreenName: ""
    property string pendingPassword: ""
    property bool busy: false
    property string errorText: ""
    property string lastUser: ""

    readonly property var selectedUser: users.length > 0
        ? users[Math.max(0, Math.min(selectedUserIndex, users.length - 1))]
        : ({ name: "", fullName: "", avatar: "" })

    readonly property var selectedSession: sessions.length > 0
        ? sessions[Math.max(0, Math.min(selectedSessionIndex, sessions.length - 1))]
        : ({ name: "Plasma (Wayland)", command: ["startplasma-wayland"], env: ["XDG_SESSION_TYPE=wayland", "XDG_CURRENT_DESKTOP=KDE", "XDG_SESSION_DESKTOP=KDE", "DESKTOP_SESSION=plasma"] })

    KeyboardIndicator.KeyState {
        id: capsLockState
        key: Qt.Key_CapsLock
    }

    Keyboards.KeyboardLayout {
        id: keyboardLayout
    }

    readonly property string layoutShortName: {
        const list = keyboardLayout.layoutsList
        if (!list || !list.length) return ""
        const current = list[keyboardLayout.layout]
        if (!current) return ""
        const name = String(current.shortName || "").toUpperCase()
        return name === "US" ? "EN" : name
    }

    readonly property string layoutLongName: {
        const list = keyboardLayout.layoutsList
        if (!list || !list.length) return ""
        const current = list[keyboardLayout.layout]
        return current ? String(current.longName || "") : ""
    }

    function applyInitialSelection(): void {
        if (!users.length) return
        if (lastUser) {
            const idx = users.findIndex(u => u.name === lastUser)
            if (idx >= 0) {
                selectedUserIndex = idx
                return
            }
        }
        selectedUserIndex = 0
    }

    // Load greeter config (sessions, static user list with resolved avatars, fallback defaults).
    FileView {
        id: configFile
        path: Quickshell.env("SEQUOIA_GREETER_CONFIG") || "/etc/sequoia/greeter.json"
        blockLoading: true
        onLoaded: {
            try {
                const parsed = JSON.parse(text())
                if (Array.isArray(parsed.sessions) && parsed.sessions.length > 0)
                    root.sessions = parsed.sessions
                if (Array.isArray(parsed.users) && parsed.users.length > 0) {
                    root.users = parsed.users
                    root.applyInitialSelection()
                }
            } catch (e) {
                console.warn("sequoia-greeter: failed to parse greeter.json:", e)
            }
        }
    }

    // Remember the most recently logged-in user across reboots.
    FileView {
        id: lastUserFile
        path: "/var/cache/sequoia-greeter/last-user"
        blockLoading: true
        printErrors: false
        onLoaded: {
            root.lastUser = text().trim()
            root.applyInitialSelection()
        }
    }

    // Fallback: if greeter.json had no users, scan /etc/passwd for human accounts (UID 1000..60000).
    FileView {
        id: passwdFile
        path: "/etc/passwd"
        blockLoading: true
        printErrors: false
        onLoaded: {
            if (root.users.length > 0) return
            const found = []
            for (const line of text().split("\n")) {
                if (!line || line.startsWith("#")) continue
                const parts = line.split(":")
                if (parts.length < 7) continue
                const name = parts[0]
                const uid = parseInt(parts[2], 10)
                const gecos = (parts[4] || "").split(",")[0].trim()
                const shell = parts[6] || ""
                if (uid >= 1000 && uid < 60000 && !shell.endsWith("/nologin") && !shell.endsWith("/false")) {
                    found.push({
                        name: name,
                        fullName: gecos || name,
                        avatar: ""
                    })
                }
            }
            if (found.length > 0) {
                root.users = found
                root.applyInitialSelection()
            }
        }
    }

    Process {
        id: saveLastUserProc
        command: ["sh", "-c", "printf '%s\\n' \"$1\" > /var/cache/sequoia-greeter/last-user 2>/dev/null || true", "--", root.selectedUser.name]
    }

    Process {
        id: powerProc
    }

    function runPower(action: string): void {
        if (busy) return
        if (action === "suspend") powerProc.command = ["systemctl", "suspend"]
        else if (action === "reboot") powerProc.command = ["systemctl", "reboot"]
        else if (action === "poweroff") powerProc.command = ["systemctl", "poweroff"]
        else return
        powerProc.startDetached()
    }

    function beginLogin(password: string): void {
        if (busy || !selectedUser.name) return
        if (!Greetd.available) {
            errorText = ru ? "Служба входа недоступна" : "Login service unavailable"
            return
        }
        errorText = ""
        busy = true
        pendingPassword = password
        if (Greetd.state !== GreetdState.Inactive)
            Greetd.cancelSession()
        Greetd.createSession(selectedUser.name)
    }

    signal passwordRejected()

    Connections {
        target: Greetd

        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (responseRequired) {
                const pwd = root.pendingPassword
                root.pendingPassword = ""
                Greetd.respond(pwd)
            } else if (error && message) {
                root.errorText = message
            }
        }

        function onReadyToLaunch() {
            saveLastUserProc.startDetached()
            const sess = root.selectedSession
            Greetd.launch(sess.command, sess.env || [], true)
        }

        function onAuthFailure(message) {
            Greetd.cancelSession()
            root.busy = false
            root.pendingPassword = ""
            root.errorText = root.ru ? "Неверный пароль" : "Wrong password"
            root.passwordRejected()
            errorClearTimer.restart()
        }

        function onError(error) {
            Greetd.cancelSession()
            root.busy = false
            root.pendingPassword = ""
            root.errorText = error || (root.ru ? "Ошибка входа" : "Authentication error")
            root.passwordRejected()
            errorClearTimer.restart()
        }
    }

    Timer {
        id: errorClearTimer
        interval: 4500
        onTriggered: root.errorText = ""
    }

    Component.onCompleted: {
        if (Quickshell.screens.length > 0 && !activeScreenName)
            activeScreenName = Quickshell.screens[0].name
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property ShellScreen modelData

            readonly property bool isActiveScreen: {
                if (root.activeScreenName)
                    return modelData.name === root.activeScreenName
                return Quickshell.screens.length > 0 && Quickshell.screens[0] === modelData
            }

            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            color: Sequoia.SessionStyle.colors.backdrop
            WlrLayershell.namespace: "sequoia-greeter"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.exclusiveZone: -1
            WlrLayershell.keyboardFocus: isActiveScreen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Component.onCompleted: {
                if (isActiveScreen) Qt.callLater(() => authField.focusInput())
            }
            onIsActiveScreenChanged: {
                if (isActiveScreen) Qt.callLater(() => authField.focusInput())
            }

            Connections {
                target: root
                function onPasswordRejected() {
                    if (win.isActiveScreen) authField.rejectPassword()
                }
            }

            Sequoia.SessionBackdrop {
                id: backdrop
                anchors.fill: parent
                asynchronous: false
            }

            HoverHandler {
                onHoveredChanged: {
                    if (hovered) root.activeScreenName = win.modelData.name
                }
            }

            MouseArea {
                anchors.fill: parent
                onPressed: {
                    root.activeScreenName = win.modelData.name
                    authField.focusInput()
                }
            }

            // Top-right macOS Sequoia status cluster
            RowLayout {
                id: topRight
                visible: win.isActiveScreen
                anchors {
                    top: parent.top
                    right: parent.right
                    topMargin: Sequoia.SessionStyle.layout.statusTopInset + 4
                    rightMargin: Sequoia.SessionStyle.layout.statusTrailingInset
                }
                spacing: 12

                // Session selector pill (only shown when > 1 session is installed)
                Rectangle {
                    visible: root.sessions.length > 1
                    implicitWidth: sessionLabel.implicitWidth + 18
                    implicitHeight: 22
                    radius: height / 2
                    color: sessionArea.containsMouse ? "#38ffffff" : "#22ffffff"

                    Text {
                        id: sessionLabel
                        anchors.centerIn: parent
                        text: root.selectedSession.name
                        color: Sequoia.SessionStyle.colors.foreground
                        font.family: Sequoia.SessionStyle.fonts.text
                        font.pixelSize: Sequoia.SessionStyle.metrics.type.caption
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: sessionArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (sessionMenu.opened) sessionMenu.close()
                            else sessionMenu.popup(parent, parent.width - sessionMenu.implicitWidth, parent.height + 6)
                        }
                    }

                    Sequoia.SessionMenu {
                        id: sessionMenu
                        Repeater {
                            model: root.sessions
                            MenuItem {
                                required property var modelData
                                required property int index
                                text: modelData.name
                                checkable: true
                                checked: root.selectedSessionIndex === index
                                onTriggered: root.selectedSessionIndex = index
                            }
                        }
                    }
                }

                Sequoia.SessionStatus {
                    layoutLabel: root.layoutShortName
                    layoutDescription: root.layoutLongName
                    layoutInteractive: keyboardLayout.layoutsList && keyboardLayout.layoutsList.length > 1
                    powerVisible: false
                    onLayoutRequested: {
                        keyboardLayout.switchToNextLayout()
                        authField.focusInput()
                    }
                }
            }

            // Frosted macOS Sequoia Date & Clock on every monitor
            Sequoia.SessionClock {
                backdrop: backdrop
            }

            // Auth block (avatar + frosted password pill) on active monitor
            Sequoia.SessionPasswordField {
                id: authField
                visible: win.isActiveScreen
                backdrop: backdrop
                accountName: root.selectedUser.fullName || root.selectedUser.name
                avatarSource: root.selectedUser.avatar ? ("file://" + root.selectedUser.avatar) : ""
                placeholderText: root.ru ? "Введите пароль" : "Enter Password"
                hintText: root.selectedUser.fullName || root.selectedUser.name
                errorText: root.errorText
                promptActive: true
                busy: root.busy
                capsLockOn: capsLockState.locked
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.round(parent.height * 0.76)

                onSubmitted: password => root.beginLogin(password)
            }

            // Multi-user switcher pills (only shown when > 1 user exists)
            Row {
                visible: win.isActiveScreen && root.users.length > 1 && !root.busy
                anchors {
                    horizontalCenter: parent.horizontalCenter
                    bottom: powerBar.top
                    bottomMargin: 16
                }
                spacing: 8

                Repeater {
                    model: root.users
                    Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool chosen: index === root.selectedUserIndex
                        width: userText.implicitWidth + 20
                        height: 24
                        radius: height / 2
                        color: chosen ? "#44ffffff" : (userArea.containsMouse ? "#2cffffff" : "#1affffff")
                        border.width: chosen ? 1 : 0
                        border.color: "#55ffffff"

                        Text {
                            id: userText
                            anchors.centerIn: parent
                            text: modelData.fullName || modelData.name
                            color: Sequoia.SessionStyle.colors.foreground
                            font.family: Sequoia.SessionStyle.fonts.text
                            font.pixelSize: Sequoia.SessionStyle.metrics.type.caption
                            font.weight: chosen ? Font.DemiBold : Font.Medium
                        }

                        MouseArea {
                            id: userArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.selectedUserIndex = index
                                root.errorText = ""
                                authField.clearPassword()
                                authField.focusInput()
                            }
                        }
                    }
                }
            }

            // Bottom macOS Login Window power buttons (Sleep, Restart, Shut Down)
            component LoginPowerButton: Item {
                id: pbtn
                required property string label
                required property string iconKind
                signal triggered()

                width: 78
                height: 54

                Column {
                    anchors.centerIn: parent
                    spacing: 5

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 32
                        height: 32
                        radius: height / 2
                        color: pArea.pressed ? "#4dffffff" : pArea.containsMouse ? "#38ffffff" : "#22ffffff"
                        border.width: 1
                        border.color: "#2bffffff"

                        // Sleep crescent
                        Shape {
                            visible: pbtn.iconKind === "sleep"
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeColor: "transparent"
                                strokeWidth: 0
                                fillColor: Sequoia.SessionStyle.colors.foreground
                                fillRule: ShapePath.WindingFill
                                PathSvg {
                                    path: "M 11.4,10.2 C 8.3,10.2 6.3,8.2 6.3,5.0 C 6.3,4.2 6.5,3.3 6.7,2.8 C 6.8,2.5 6.6,2.1 6.2,2.1 C 3.8,3.1 2.2,5.4 2.2,7.9 C 2.2,11.3 5.0,14.0 8.4,14.0 C 11.0,14.0 13.1,12.5 13.9,10.5 C 14.0,10.2 13.8,9.8 13.4,9.8 C 12.8,10.0 12.2,10.2 11.4,10.2 Z"
                                }
                            }
                        }

                        // Restart open circle arrow
                        Shape {
                            visible: pbtn.iconKind === "restart"
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeColor: Sequoia.SessionStyle.colors.foreground
                                strokeWidth: 1.5
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                joinStyle: ShapePath.RoundJoin
                                PathSvg {
                                    path: "M 12.5,8.6 A 4.6,4.6 0 1,1 8.0,4.0 L 9.8,4.0 M 8.2,2.2 L 10.1,4.0 L 8.2,5.8"
                                }
                            }
                        }

                        // Shut Down power symbol
                        Shape {
                            visible: pbtn.iconKind === "poweroff"
                            anchors.centerIn: parent
                            width: 16
                            height: 16
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeColor: Sequoia.SessionStyle.colors.foreground
                                strokeWidth: 1.5
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                PathSvg {
                                    path: "M 8,2.4 L 8,7.8 M 5.1,4.2 A 4.8,4.8 0 1,0 10.9,4.2"
                                }
                            }
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: pbtn.label
                        color: Sequoia.SessionStyle.colors.loginHint
                        font.family: Sequoia.SessionStyle.fonts.text
                        font.pixelSize: Sequoia.SessionStyle.metrics.type.caption
                        font.weight: Font.Medium
                    }
                }

                MouseArea {
                    id: pArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pbtn.triggered()
                }
            }

            Row {
                id: powerBar
                visible: win.isActiveScreen && !root.busy
                anchors {
                    horizontalCenter: parent.horizontalCenter
                    bottom: parent.bottom
                    bottomMargin: 22
                }
                spacing: 24

                LoginPowerButton {
                    label: root.ru ? "Режим сна" : "Sleep"
                    iconKind: "sleep"
                    onTriggered: root.runPower("suspend")
                }
                LoginPowerButton {
                    label: root.ru ? "Перезагрузить" : "Restart"
                    iconKind: "restart"
                    onTriggered: root.runPower("reboot")
                }
                LoginPowerButton {
                    label: root.ru ? "Выключить" : "Shut Down"
                    iconKind: "poweroff"
                    onTriggered: root.runPower("poweroff")
                }
            }
        }
    }
}
