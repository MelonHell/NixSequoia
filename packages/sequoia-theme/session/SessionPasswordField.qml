import QtQuick
import QtQuick.Controls

// Shared macOS Sequoia authentication block: avatar, user name morphing into frosted password pill,
// inline submit arrow, horizontal shake on failure, and hint/status line.
Item {
    id: auth

    property Item backdrop
    property string accountName: ""
    property url avatarSource
    property string hintText: ""
    property string errorText: ""
    property string placeholderText: ""
    property bool promptActive: false
    property bool busy: false
    property bool capsLockOn: false
    property alias passwordText: passwordInput.text

    signal submitted(string password)
    signal promptRequested()

    implicitWidth: Math.max(SessionStyle.layout.authWidth + 48, 260)
    implicitHeight: 132

    function focusInput() {
        passwordInput.forceActiveFocus()
    }

    function clearPassword() {
        passwordInput.text = ""
    }

    function injectText(text) {
        if (!text || busy) return
        promptRequested()
        passwordInput.text += text
        passwordInput.cursorPosition = passwordInput.text.length
        passwordInput.forceActiveFocus()
    }

    function rejectPassword() {
        passwordInput.text = ""
        shakeAnim.restart()
        passwordInput.forceActiveFocus()
    }

    SessionAvatar {
        id: avatar
        y: 0
        source: auth.avatarSource
        Accessible.name: auth.accountName

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                auth.promptRequested()
                auth.focusInput()
            }
        }
    }

    // Center slot: shows user name when idle, smoothly crossfades into the password pill when active,
    // or a progress bar while authenticating (exact macOS Sequoia Lock Screen behavior).
    Item {
        id: centerSlot
        anchors.horizontalCenter: parent.horizontalCenter
        y: avatar.height + 13
        width: SessionStyle.layout.authWidth
        height: SessionStyle.layout.authHeight

        Text {
            id: nameLabel
            anchors.centerIn: parent
            text: auth.accountName
            color: SessionStyle.colors.foreground
            font.family: SessionStyle.fonts.text
            font.pixelSize: SessionStyle.layout.accountNameSize
            font.weight: Font.DemiBold
            opacity: !auth.promptActive && !auth.busy ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    auth.promptRequested()
                    auth.focusInput()
                }
            }
        }

        Item {
            id: pillWrapper
            anchors.fill: parent
            opacity: auth.promptActive && !auth.busy ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            transform: Translate { id: shakeOffset; x: 0 }
            SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: shakeOffset; property: "x"; to: -10; duration: 45; easing.type: Easing.OutQuad }
                NumberAnimation { target: shakeOffset; property: "x"; to: 10; duration: 60; easing.type: Easing.InOutQuad }
                NumberAnimation { target: shakeOffset; property: "x"; to: -8; duration: 55; easing.type: Easing.InOutQuad }
                NumberAnimation { target: shakeOffset; property: "x"; to: 8; duration: 55; easing.type: Easing.InOutQuad }
                NumberAnimation { target: shakeOffset; property: "x"; to: -4; duration: 45; easing.type: Easing.InOutQuad }
                NumberAnimation { target: shakeOffset; property: "x"; to: 0; duration: 45; easing.type: Easing.OutQuad }
            }

            SessionPasswordSurface {
                anchors.fill: parent
                backdrop: auth.backdrop
                buttonFocused: submitArea.containsMouse
            }

            TextInput {
                id: passwordInput
                anchors {
                    left: parent.left
                    right: submitButton.left
                    verticalCenter: parent.verticalCenter
                    leftMargin: SessionStyle.layout.authLeadingPadding
                    rightMargin: 4
                }
                echoMode: TextInput.Password
                passwordCharacter: "\u25cf"
                passwordMaskDelay: 0
                color: SessionStyle.colors.foreground
                selectionColor: SessionStyle.palette.selection.activeBackground
                selectedTextColor: SessionStyle.palette.selection.foreground
                font.family: SessionStyle.fonts.text
                font.pixelSize: text.length > 0 ? SessionStyle.layout.authBulletSize : SessionStyle.metrics.type.supporting
                font.letterSpacing: text.length > 0 ? 1.5 : 0
                clip: true
                enabled: !auth.busy
                onAccepted: {
                    if (!auth.busy) auth.submitted(text)
                }

                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    text: auth.placeholderText
                    color: SessionStyle.colors.passwordPlaceholder
                    font.family: SessionStyle.fonts.text
                    font.pixelSize: SessionStyle.metrics.type.supporting
                    visible: passwordInput.text.length === 0
                    elide: Text.ElideRight
                }
            }

            Item {
                id: submitButton
                anchors {
                    right: parent.right
                    rightMargin: 3
                    verticalCenter: parent.verticalCenter
                }
                width: 22
                height: 22
                opacity: passwordInput.text.length > 0 ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 120 } }

                SessionPasswordArrow {
                    anchors.fill: parent
                    highlighted: submitArea.containsMouse || submitArea.pressed
                }

                MouseArea {
                    id: submitArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (!auth.busy) auth.submitted(passwordInput.text)
                    }
                }
            }
        }

        // Busy indicator pill (exact same geometry as password pill — zero layout jump)
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: SessionStyle.colors.progressSurface
            opacity: auth.busy ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 150 } }

            Rectangle {
                id: track
                anchors.centerIn: parent
                width: parent.width - 26
                height: 2
                radius: 1
                color: SessionStyle.colors.progressTrack

                Rectangle {
                    width: 32
                    height: parent.height
                    radius: 1
                    color: SessionStyle.colors.progressFill

                    SequentialAnimation on x {
                        running: auth.busy
                        loops: Animation.Infinite
                        NumberAnimation { from: 0; to: track.width - 32; duration: 700; easing.type: Easing.InOutQuad }
                        NumberAnimation { from: track.width - 32; to: 0; duration: 700; easing.type: Easing.InOutQuad }
                    }
                }
            }
        }
    }

    // Hint / CapsLock / Error line directly below pill
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: centerSlot.y + centerSlot.height + 11
        text: {
            const parts = []
            if (auth.capsLockOn) parts.push("Caps Lock")
            if (auth.errorText) parts.push(auth.errorText)
            if (parts.length > 0) return parts.join(" · ")
            return auth.hintText
        }
        color: auth.errorText ? "#ff9f9a" : SessionStyle.colors.loginHint
        font.family: SessionStyle.fonts.text
        font.pixelSize: SessionStyle.metrics.type.caption
        font.weight: Font.Medium
    }
}
