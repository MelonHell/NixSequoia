import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.design
import qs.i18n

Rectangle {
    id: card
    readonly property var players: Array.from(Mpris.players.values)
    property string selectedDbusName: ""
    readonly property var player: {
        if (!players.length) return null
        if (selectedDbusName) {
            const picked = players.find(p => p.dbusName === selectedDbusName)
            if (picked) return picked
        }
        return players.find(p => p.isPlaying) ?? players[0]
    }
    readonly property int playerIndex: player ? Math.max(0, players.indexOf(player)) : -1
    readonly property bool hasDuration: !!player && player.lengthSupported && player.length > 0
    readonly property bool canSeek: hasDuration && player.positionSupported && player.canSeek
    property real displayPosition: 0
    property bool scrubbing: false

    radius: Theme.radius.popover
    color: Theme.materials.floatingControlFill
    border.width: 1
    border.color: Theme.palette.state.border
    implicitHeight: content.implicitHeight + Theme.space.m * 2

    function syncPosition(): void {
        if (scrubbing) return
        displayPosition = player && player.positionSupported ? Math.max(0, player.position) : 0
    }

    function selectOffset(delta: int): void {
        if (players.length < 2) return
        const next = (playerIndex + delta + players.length) % players.length
        selectedDbusName = players[next]?.dbusName || ""
    }

    function formatTime(seconds: real): string {
        if (!isFinite(seconds) || seconds < 0) return "0:00"
        const total = Math.floor(seconds)
        const hours = Math.floor(total / 3600)
        const minutes = Math.floor((total % 3600) / 60)
        const secs = total % 60
        const pad = n => n < 10 ? "0" + n : String(n)
        return hours > 0 ? hours + ":" + pad(minutes) + ":" + pad(secs) : minutes + ":" + pad(secs)
    }

    onPlayerChanged: syncPosition()
    onVisibleChanged: if (visible) syncPosition()
    Component.onCompleted: syncPosition()

    Timer {
        interval: Theme.delay.mediaTick
        repeat: true
        running: card.visible && !!card.player?.isPlaying && !!card.player?.positionSupported && !card.scrubbing
        onTriggered: card.syncPosition()
    }

    Connections {
        target: card.player
        function onPositionChanged() { card.syncPosition() }
        function onPlaybackStateChanged() { card.syncPosition() }
    }

    ColumnLayout {
        id: content
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.space.m }
        spacing: Theme.space.m

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.space.m

            Rectangle {
                id: artBox
                Layout.preferredWidth: 48
                Layout.preferredHeight: 48
                radius: Theme.radius.row
                color: Theme.palette.surface.secondary
                border.color: Theme.palette.state.border
                clip: true

                Image {
                    id: art
                    anchors.fill: parent
                    source: card.player?.trackArtUrl || ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                    visible: status === Image.Ready
                }

                StatusSymbol {
                    anchors.centerIn: parent
                    symbol: "music"
                    visible: !art.visible
                    opacity: 0.7
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: !!card.player?.canRaise
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: card.player?.raise()
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: Theme.space.xxs

                ShellText {
                    Layout.fillWidth: true
                    text: card.player?.trackTitle || card.player?.identity || ""
                    role: ShellText.Section
                    elide: Text.ElideRight
                }

                ShellText {
                    Layout.fillWidth: true
                    visible: !!text
                    text: [card.player?.trackArtist, card.player?.trackAlbum].filter(Boolean).join(" · ")
                    role: ShellText.Caption
                    color: Theme.palette.text.secondaryLabel
                    elide: Text.ElideRight
                }

                RowLayout {
                    visible: card.players.length > 1
                    Layout.fillWidth: true
                    spacing: Theme.space.xs

                    CapsuleButton {
                        round: true
                        symbol: "chevronLeft"
                        implicitHeight: 18
                        Accessible.name: I18n.strings.previousPlayer
                        onClicked: card.selectOffset(-1)
                    }
                    ShellText {
                        Layout.fillWidth: true
                        text: card.player?.identity || ""
                        role: ShellText.Caption
                        color: Theme.palette.text.secondaryLabel
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                    }
                    CapsuleButton {
                        round: true
                        symbol: "chevronRight"
                        implicitHeight: 18
                        Accessible.name: I18n.strings.nextPlayer
                        onClicked: card.selectOffset(1)
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: card.hasDuration
            spacing: Theme.space.xxs

            Item {
                id: seekBar
                Layout.fillWidth: true
                Layout.preferredHeight: 12
                readonly property real progress: card.hasDuration
                    ? Math.max(0, Math.min(1, card.displayPosition / card.player.length)) : 0

                Rectangle {
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                    height: 4
                    radius: height / 2
                    color: Theme.palette.control.track

                    Rectangle {
                        width: parent.width * seekBar.progress
                        height: parent.height
                        radius: height / 2
                        color: Theme.palette.text.document
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: card.canSeek
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    function seekAt(mouseX: real): void {
                        if (!card.canSeek || width <= 0) return
                        const ratio = Math.max(0, Math.min(1, mouseX / width))
                        card.displayPosition = ratio * card.player.length
                    }
                    onPressed: mouse => {
                        card.scrubbing = true
                        seekAt(mouse.x)
                    }
                    onPositionChanged: mouse => {
                        if (pressed) seekAt(mouse.x)
                    }
                    onReleased: mouse => {
                        seekAt(mouse.x)
                        if (card.canSeek) card.player.position = card.displayPosition
                        card.scrubbing = false
                    }
                    onCanceled: {
                        card.scrubbing = false
                        card.syncPosition()
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                ShellText {
                    text: card.formatTime(card.displayPosition)
                    role: ShellText.Caption
                    color: Theme.palette.text.secondaryLabel
                }
                Item { Layout.fillWidth: true }
                ShellText {
                    text: card.formatTime(card.player?.length ?? 0)
                    role: ShellText.Caption
                    color: Theme.palette.text.secondaryLabel
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theme.space.m
            CapsuleButton {
                round: true
                symbol: "mediaPrevious"
                Accessible.name: I18n.strings.previousTrack
                enabled: !!card.player?.canGoPrevious
                onClicked: card.player.previous()
            }
            CapsuleButton {
                round: true
                symbol: card.player?.isPlaying ? "mediaPause" : "mediaPlay"
                Accessible.name: I18n.strings.playPause
                enabled: !!card.player?.canTogglePlaying
                onClicked: card.player.togglePlaying()
            }
            CapsuleButton {
                round: true
                symbol: "mediaNext"
                Accessible.name: I18n.strings.nextTrack
                enabled: !!card.player?.canGoNext
                onClicked: card.player.next()
            }
        }
    }
}
