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
    // "meter" = classic Sequoia 200x200 square with 16 segments; "layout" = compact layout pill.
    property string mode: "meter"
    property string symbol: "volumeMedium"
    property string label: ""
    property string badge: ""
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
    readonly property int filledSegments: muted ? 0 : Math.max(0, Math.min(16, Math.round(level * 16)))

    screen: targetScreen
    visible: targetScreen !== null && (active || card.opacity > 0)
    anchors { bottom: true }
    margins { bottom: 140 }
    implicitWidth: 224
    implicitHeight: 204
    exclusionMode: ExclusionMode.Ignore
    layer: WlrLayer.Overlay
    namespace: "sequoia-osd"
    keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}
    BackgroundEffect.blurRegion: visible && card.opacity > 0 ? card.blurRegion : null

    function showMeter(nextSymbol: string, nextLabel: string, nextDetail: string, nextLevel: real, isMuted: bool): void {
        if (!armed || !targetScreen) return
        mode = "meter"
        symbol = nextSymbol
        label = nextLabel
        badge = ""
        detail = nextDetail
        level = nextLevel
        muted = isMuted
        active = true
        hideTimer.restart()
    }

    function showLayout(nextBadge: string, nextLabel: string): void {
        if (!armed || !targetScreen) return
        mode = "layout"
        symbol = "keyboard"
        badge = nextBadge
        label = nextLabel
        detail = ""
        level = -1
        muted = false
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
            osd.showMeter(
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
            osd.showMeter(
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
            osd.showMeter(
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
            const display = current?.displayName?.trim() || ""
            const shortName = current?.shortName?.trim() || ""
            const code = ((!display || display.toLowerCase() === "us") && shortName.toLowerCase() === "us")
                ? "EN" : (display || shortName).toUpperCase().slice(0, 3)
            const title = current?.longName?.trim() || display || shortName
            if (!title) return
            osd.showLayout(code, title)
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
            osd.showMeter("brightness", I18n.strings.keyboardBacklight, pct + "%", val / HardwareControls.kbdBacklightMax, false)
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
                osd.showMeter("brightness", I18n.strings.brightness, Math.round(ratio * 100) + "%", ratio, false)
            }
            Component.onCompleted: osd.lastDisplayBrightness[displayName] = brightness
        }
    }

    GlassSurface {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: osd.mode === "layout" ? 216 : 200
        height: osd.mode === "layout" ? 56 : 200
        opacity: osd.active ? 1 : 0
        windowOrigin: Qt.point(x, y)
        Behavior on opacity { NumberAnimation { duration: Theme.motion.quick; easing.type: Easing.OutCubic } }

        // Classic macOS Sequoia 200x200 square OSD with centered glyph and 16 discrete segments.
        Item {
            anchors.fill: parent
            visible: osd.mode === "meter"

            StatusSymbol {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: osd.level >= 0 ? -12 : -8
                symbol: osd.symbol
                scale: 4.5
                opacity: osd.muted ? 0.6 : 0.92
            }

            // 16-segment discrete meter bar (matches real Sequoia OSDUIHelper).
            Rectangle {
                visible: osd.level >= 0
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 20; rightMargin: 20; bottomMargin: 20 }
                height: 8
                color: Theme.materials.floatingInputTint

                Row {
                    anchors { fill: parent; margins: 1 }
                    spacing: 1
                    Repeater {
                        model: 16
                        Rectangle {
                            required property int index
                            width: Math.max(1, (parent.width - 15) / 16)
                            height: parent.height
                            color: index < osd.filledSegments ? Theme.palette.text.label : "transparent"
                        }
                    }
                }
            }

            // Status caption for non-metered events (e.g. microphone mute/unmute).
            ShellText {
                visible: osd.level < 0 && osd.detail.length > 0
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 18 }
                text: osd.detail
                role: ShellText.Section
                horizontalAlignment: Text.AlignHCenter
                color: Theme.palette.text.secondaryLabel
                elide: Text.ElideRight
            }
        }

        // Compact pill for keyboard layout switch.
        RowLayout {
            visible: osd.mode === "layout"
            anchors { fill: parent; leftMargin: Theme.space.l; rightMargin: Theme.space.l }
            spacing: Theme.space.m

            Rectangle {
                Layout.preferredWidth: Math.max(28, Math.ceil(badgeLabel.implicitWidth) + 8)
                Layout.preferredHeight: 20
                radius: Theme.radius.control
                color: Theme.palette.text.label

                ShellText {
                    id: badgeLabel
                    anchors.centerIn: parent
                    text: osd.badge
                    role: ShellText.Caption
                    font.weight: Theme.type.weight.bold
                    color: Theme.palette.surface.content
                }
            }

            ShellText {
                Layout.fillWidth: true
                text: osd.label
                role: ShellText.Section
                elide: Text.ElideRight
            }
        }
    }
}
