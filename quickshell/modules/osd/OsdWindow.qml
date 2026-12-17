import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Sequoia.Material
import qs.design
import qs.i18n
import qs.services

ShellWindow {
    id: osd

    property bool armed: false
    property bool active: false
    property string symbol: "volumeMedium"
    property string label: ""
    property string detail: ""
    property real level: -1
    property bool muted: false

    property int lastVolume: -1
    property bool lastMuted: false
    property bool lastInputMuted: false
    property int lastLayout: -1
    property int lastKbdBrightness: -1
    property var lastDisplayBrightness: ({})

    readonly property ShellScreen targetScreen: ScreenService.activeScreen ?? ScreenService.connectedScreens[0] ?? null

    screen: targetScreen
    visible: targetScreen !== null && (active || card.opacity > 0)
    anchors { bottom: true }
    margins { bottom: 112 }
    implicitWidth: 236
    implicitHeight: 84
    exclusionMode: ExclusionMode.Ignore
    layer: WlrLayer.Overlay
    namespace: "sequoia-osd"
    keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}
    BackgroundEffect.blurRegion: visible && card.opacity > 0 ? card.blurRegion : null

    function show(nextSymbol: string, nextLabel: string, nextDetail: string, nextLevel: real, isMuted: bool): void {
        if (!armed || !targetScreen) return
        symbol = nextSymbol
        label = nextLabel
        detail = nextDetail
        level = nextLevel
        muted = isMuted
        active = true
        hideTimer.restart()
    }

    function snapshotCurrent(): void {
        lastVolume = AudioService.audio ? AudioService.volume : -1
        lastMuted = !!AudioService.audio?.muted
        lastInputMuted = !!AudioService.inputAudio?.muted
        lastLayout = SystemStatus.keyboard.layout
        lastKbdBrightness = HardwareControls.kbdBacklightAvailable ? HardwareControls.kbdBacklightBrightness : -1
    }

    Timer {
        id: warmup
        interval: Theme.delay.osdWarmup
        running: true
        onTriggered: {
            osd.snapshotCurrent()
            osd.armed = true
        }
    }

    Timer {
        id: hideTimer
        interval: Theme.delay.osdHide
        onTriggered: osd.active = false
    }

    Connections {
        target: AudioService
        function onVolumeChanged() {
            if (!osd.armed || !AudioService.audio) return
            if (AudioService.volume === osd.lastVolume) return
            osd.lastVolume = AudioService.volume
            const isMuted = !!AudioService.audio.muted
            osd.show(
                AudioService.volumeIcon,
                I18n.strings.volume,
                isMuted ? I18n.strings.mutedState : AudioService.volume + "%",
                AudioService.volume / 100,
                isMuted
            )
        }
    }

    Connections {
        target: AudioService.audio
        function onMutedChanged() {
            if (!osd.armed || !AudioService.audio) return
            const isMuted = !!AudioService.audio.muted
            if (isMuted === osd.lastMuted) return
            osd.lastMuted = isMuted
            osd.show(
                AudioService.volumeIcon,
                I18n.strings.volume,
                isMuted ? I18n.strings.mutedState : AudioService.volume + "%",
                AudioService.volume / 100,
                isMuted
            )
        }
    }

    Connections {
        target: AudioService.inputAudio
        function onMutedChanged() {
            if (!osd.armed || !AudioService.inputAudio) return
            const isMuted = !!AudioService.inputAudio.muted
            if (isMuted === osd.lastInputMuted) return
            osd.lastInputMuted = isMuted
            osd.show(
                isMuted ? "microphoneMuted" : "microphone",
                I18n.strings.soundInput,
                isMuted ? I18n.strings.mutedState : I18n.strings.unmutedState,
                -1,
                isMuted
            )
        }
    }

    Connections {
        target: SystemStatus.keyboard
        function onLayoutChanged() {
            if (!osd.armed) return
            const idx = SystemStatus.keyboard.layout
            if (idx === osd.lastLayout) return
            osd.lastLayout = idx
            const list = SystemStatus.keyboard.layoutsList
            if (!list || list.length < 2) return
            const current = list[idx]
            const title = current?.longName?.trim() || current?.displayName?.trim() || current?.shortName?.trim() || ""
            if (!title) return
            osd.show("keyboard", title, "", -1, false)
        }
    }

    Connections {
        target: HardwareControls
        function onKbdBacklightBrightnessChanged() {
            if (!osd.armed || !HardwareControls.kbdBacklightAvailable || HardwareControls.kbdBacklightMax <= 0) return
            const val = HardwareControls.kbdBacklightBrightness
            if (val === osd.lastKbdBrightness) return
            osd.lastKbdBrightness = val
            const pct = Math.round(val * 100 / HardwareControls.kbdBacklightMax)
            osd.show("brightness", I18n.strings.keyboardBacklight, pct + "%", val / HardwareControls.kbdBacklightMax, false)
        }
    }

    Instantiator {
        model: SystemStatus.brightness.displays
        delegate: QtObject {
            required property string displayName
            required property string label
            required property int brightness
            required property int maxBrightness
            onBrightnessChanged: {
                const prev = osd.lastDisplayBrightness[displayName]
                osd.lastDisplayBrightness[displayName] = brightness
                if (!osd.armed || prev === undefined || prev === brightness || maxBrightness <= 0) return
                const ratio = Math.max(0, Math.min(1, brightness / maxBrightness))
                osd.show("brightness", I18n.strings.brightness, Math.round(ratio * 100) + "%", ratio, false)
            }
            Component.onCompleted: osd.lastDisplayBrightness[displayName] = brightness
        }
    }

    GlassSurface {
        id: card
        anchors.centerIn: parent
        width: osd.implicitWidth - 12
        height: osd.level >= 0 ? 68 : 50
        opacity: osd.active ? 1 : 0
        windowOrigin: Qt.point(x, y)
        Behavior on opacity { NumberAnimation { duration: Theme.motion.quick; easing.type: Easing.OutCubic } }

        ColumnLayout {
            anchors { fill: parent; leftMargin: Theme.space.l; rightMargin: Theme.space.l; topMargin: Theme.space.m; bottomMargin: Theme.space.m }
            spacing: Theme.space.s

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space.m

                StatusSymbol {
                    symbol: osd.symbol
                    opacity: osd.muted ? 0.55 : 1
                }

                ShellText {
                    Layout.fillWidth: true
                    text: osd.label
                    role: ShellText.Section
                    elide: Text.ElideRight
                }

                ShellText {
                    visible: osd.detail.length > 0
                    text: osd.detail
                    role: ShellText.Supporting
                    color: Theme.palette.text.secondaryLabel
                }
            }

            Rectangle {
                visible: osd.level >= 0
                Layout.fillWidth: true
                Layout.preferredHeight: 6
                radius: height / 2
                color: Theme.palette.control.track

                Rectangle {
                    width: osd.muted ? 0 : parent.width * Math.max(0, Math.min(1, osd.level))
                    height: parent.height
                    radius: height / 2
                    color: Theme.palette.text.document
                    Behavior on width { NumberAnimation { duration: Theme.motion.instant; easing.type: Easing.OutCubic } }
                }
            }
        }
    }
}
