import QtQml
import QtQuick
import QtQuick.Controls
import org.kde.coreaddons as KCoreAddons
import org.kde.kscreenlocker as ScreenLocker
import org.kde.plasma.private.keyboardindicator as KeyboardIndicator
import org.kde.plasma.private.sessions
import org.kde.plasma.workspace.keyboardlayout as Keyboards

import "session" as Sequoia

Item {
    id: lockScreenUi

    readonly property bool ru: Qt.locale().name.startsWith("ru")
    property string pendingPassword: ""
    property bool authenticating: false
    property string errorText: ""
    property bool promptOpen: false

    // KScreenLocker shares one QQmlContext across outputs: capture this screen's wallpaper immediately.
    property Item screenBackdrop
    Component.onCompleted: {
        screenBackdrop = wallpaper
        authenticator.startAuthenticating()
    }

    KCoreAddons.KUser {
        id: account
    }

    SessionManagement {
        id: sessionManagement
        onAboutToSuspend: {
            authField.clearPassword()
            lockScreenUi.promptOpen = false
            lockScreenUi.errorText = ""
        }
    }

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

    function openPrompt(): void {
        if (Window.window) Window.window.requestActivate()
        promptOpen = true
        authenticator.startAuthenticating()
        authField.focusInput()
        idleHideTimer.restart()
    }

    function submitPassword(password: string): void {
        if (authenticating) return
        errorText = ""
        authenticating = true
        if (authenticator.pamTimeout) {
            pendingPassword = password
        } else {
            authenticator.respond(password)
        }
    }

    Connections {
        target: root
        function onClearPassword() {
            authField.clearPassword()
        }
    }

    Connections {
        target: authenticator

        function onFailed(kind) {
            if (kind !== 0) return
            lockScreenUi.authenticating = false
            lockScreenUi.pendingPassword = ""
            lockScreenUi.promptOpen = true
            lockScreenUi.errorText = lockScreenUi.ru ? "Неверный пароль" : "Wrong password"
            root.clearPassword()
            authField.rejectPassword()
            authenticator.startAuthenticating()
            errorClearTimer.restart()
            idleHideTimer.restart()
        }

        function onSucceeded() {
            lockScreenUi.authenticating = false
            lockScreenUi.pendingPassword = ""
            authenticator.stopAuthenticating()
            Qt.quit()
        }

        function onPamTimeoutChanged() {
            if (!authenticator.pamTimeout && lockScreenUi.pendingPassword.length > 0) {
                const pwd = lockScreenUi.pendingPassword
                lockScreenUi.pendingPassword = ""
                authenticator.respond(pwd)
            }
        }

        function onErrorMessageChanged() {
            if (authenticator.errorMessage) {
                lockScreenUi.errorText = authenticator.errorMessage
                errorClearTimer.restart()
            }
        }

        function onInfoMessageChanged() {
            if (authenticator.infoMessage) {
                lockScreenUi.errorText = authenticator.infoMessage
                errorClearTimer.restart()
            }
        }

        function onPromptForSecretChanged() {
            if (lockScreenUi.promptOpen) authField.focusInput()
        }
    }

    // Keep PAM alive while the prompt is open on the active output.
    Timer {
        interval: 1000
        repeat: true
        running: !authenticator.unlocked && lockScreenUi.promptOpen && activeScreenMonitor.active
        onTriggered: authenticator.startAuthenticating()
    }

    // Return to clean idle avatar + name state after 45s of inactivity with an empty field.
    Timer {
        id: idleHideTimer
        interval: 45000
        onTriggered: {
            if (!powerMenu.opened && !lockScreenUi.authenticating && authField.passwordText.length === 0) {
                lockScreenUi.promptOpen = false
                lockScreenUi.errorText = ""
            }
        }
    }

    Timer {
        id: errorClearTimer
        interval: 4000
        onTriggered: lockScreenUi.errorText = ""
    }

    ScreenLocker.ActiveScreenMonitor {
        id: activeScreenMonitor
        lockscreenState: ScreenLocker.LockscreenState
        window: lockScreenUi.Window.window
        onActiveChanged: {
            if (!active) {
                lockScreenUi.promptOpen = false
            }
        }
    }

    MouseArea {
        id: interactionLayer
        anchors.fill: parent
        hoverEnabled: true
        focus: true

        onPressed: {
            if (!lockScreenUi.promptOpen) lockScreenUi.openPrompt()
            else idleHideTimer.restart()
        }

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                if (lockScreenUi.promptOpen && !lockScreenUi.authenticating) {
                    authField.clearPassword()
                    lockScreenUi.promptOpen = false
                    lockScreenUi.errorText = ""
                    event.accepted = true
                    return
                }
                // Let kscreenlocker turn off the display when pressing Escape on idle screen.
                event.accepted = false
                return
            }
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (!lockScreenUi.promptOpen) {
                    lockScreenUi.openPrompt()
                    event.accepted = true
                }
                return
            }
            if (!lockScreenUi.promptOpen && event.text && event.text.length > 0
                    && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                const code = event.text.charCodeAt(0)
                if (code >= 32 && code !== 127) {
                    lockScreenUi.openPrompt()
                    authField.injectText(event.text)
                    event.accepted = true
                }
            }
        }
    }

    // Top-right macOS Sequoia status cluster: keyboard layout, battery, network, power menu.
    Sequoia.SessionStatus {
        id: statusCluster
        anchors {
            top: parent.top
            right: parent.right
            topMargin: Sequoia.SessionStyle.layout.statusTopInset
            rightMargin: Sequoia.SessionStyle.layout.statusTrailingInset
        }
        layoutLabel: lockScreenUi.layoutShortName
        layoutDescription: lockScreenUi.layoutLongName
        layoutInteractive: keyboardLayout.layoutsList && keyboardLayout.layoutsList.length > 1
        powerVisible: sessionManagement.canSuspend || sessionManagement.canReboot || sessionManagement.canShutdown
        onLayoutRequested: {
            keyboardLayout.switchToNextLayout()
            if (lockScreenUi.promptOpen) authField.focusInput()
        }
        onPowerRequested: {
            if (powerMenu.opened) powerMenu.close()
            else powerMenu.popup(statusCluster, statusCluster.width - powerMenu.implicitWidth, statusCluster.height + 6)
        }
    }

    Sequoia.SessionMenu {
        id: powerMenu
        MenuItem {
            visible: sessionManagement.canSuspend
            height: visible ? implicitHeight : 0
            text: lockScreenUi.ru ? "Режим сна" : "Sleep"
            onTriggered: sessionManagement.suspend()
        }
        MenuItem {
            visible: sessionManagement.canHibernate
            height: visible ? implicitHeight : 0
            text: lockScreenUi.ru ? "Гибернация" : "Hibernate"
            onTriggered: sessionManagement.hibernate()
        }
        MenuItem {
            visible: sessionManagement.canReboot
            height: visible ? implicitHeight : 0
            text: lockScreenUi.ru ? "Перезагрузить" : "Restart"
            onTriggered: sessionManagement.requestReboot(SessionManagement.NoConfirmation)
        }
        MenuItem {
            visible: sessionManagement.canShutdown
            height: visible ? implicitHeight : 0
            text: lockScreenUi.ru ? "Выключить" : "Shut Down"
            onTriggered: sessionManagement.requestShutdown(SessionManagement.NoConfirmation)
        }
    }

    // Frosted macOS Sequoia Date & Clock at top center (visible on all monitors).
    Sequoia.SessionClock {
        backdrop: lockScreenUi.screenBackdrop
    }

    // macOS Sequoia Avatar + Name / Frosted Password Pill at lower center (active screen).
    Sequoia.SessionPasswordField {
        id: authField
        visible: activeScreenMonitor.active || !lockScreenUi.Window.window
        backdrop: lockScreenUi.screenBackdrop
        accountName: account.fullName || kscreenlocker_userName || account.loginName
        avatarSource: kscreenlocker_userImage || account.faceIconUrl
        placeholderText: lockScreenUi.ru ? "Введите пароль" : "Enter Password"
        hintText: lockScreenUi.ru ? "Введите пароль для разблокировки" : "Enter Password to Unlock"
        errorText: lockScreenUi.errorText
        promptActive: lockScreenUi.promptOpen
        busy: lockScreenUi.authenticating
        capsLockOn: capsLockState.locked
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * Sequoia.SessionStyle.layout.avatarCenter - Sequoia.SessionStyle.layout.avatarSize / 2)

        onPromptRequested: lockScreenUi.openPrompt()
        onSubmitted: password => lockScreenUi.submitPassword(password)
        onPasswordTextChanged: if (passwordText.length > 0) idleHideTimer.restart()
    }

    Loader {
        z: 2
        active: root.viewVisible
        source: "LockOsd.qml"
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: 24
        }
    }
}
