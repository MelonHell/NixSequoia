import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.design
import qs.i18n
import qs.services

StatusPopover {
    id: center

    required property StatusPopoverAnchor defaultAnchor
    property StatusPopoverAnchor opener: defaultAnchor
    property string page: "overview"

    anchorItem: opener
    scrollable: true
    preferredWidth: 320
    maxContentHeight: 520
    suppressEscape: page === "wifi" && !!NetworkStatus.passwordNetwork
    property StatusPopoverAnchor pendingAnchor: null
    property string pendingPage: ""

    function toggleFrom(anchor: StatusPopoverAnchor, nextPage: string) {
        if (visible && opener === anchor) {
            close()
        } else if (visible) {
            pendingAnchor = anchor
            pendingPage = nextPage
            close()
        } else {
            opener = anchor
            page = nextPage
            open()
        }
    }

    onClosed: {
        if (pendingAnchor) {
            const nextAnchor = pendingAnchor
            const nextPage = pendingPage
            pendingAnchor = null
            pendingPage = ""
            Qt.callLater(() => {
                opener = nextAnchor
                page = nextPage
                open()
            })
            return
        }
        page = "overview"
        opener = defaultAnchor
    }
    onPageChanged: Qt.callLater(resetScroll)

    component Tile: ShellButton {
        id: tile
        required property string detail
        property bool opensPage
        property bool engaged
        Layout.fillWidth: true
        implicitHeight: 50
        horizontalPadding: 10
        Accessible.name: text
        Accessible.description: detail

        contentItem: RowLayout {
            spacing: 4
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                ShellText {
                    Layout.fillWidth: true
                    text: tile.text
                    color: tile.engaged ? Theme.palette.selection.foreground : Theme.palette.text.label
                    role: ShellText.Section
                    elide: Text.ElideRight
                }
                ShellText {
                    Layout.fillWidth: true
                    text: tile.detail
                    color: tile.engaged ? Theme.palette.selection.foreground : Theme.palette.text.secondaryLabel
                    role: ShellText.Supporting
                    elide: Text.ElideRight
                }
            }
            StatusSymbol { visible: tile.opensPage; symbol: "chevronRight"; opacity: 0.6 }
        }
        fill: engaged ? Theme.palette.control.accentFill : Theme.materials.floatingControlFill
    }

    RowLayout {
        visible: center.page !== "overview"
        Layout.fillWidth: true
        CapsuleButton {
            round: true
            symbol: "chevronLeft"
            Accessible.name: I18n.strings.controlCenterBack
            onClicked: center.page = "overview"
        }
        ShellText {
            role: ShellText.Section
            text: center.page === "sound" ? I18n.strings.controlCenterSound
                : center.page === "focus" ? I18n.strings.focusMode
                : center.page === "nightlight" ? I18n.strings.nightLight
                : center.page === "power" ? I18n.strings.powerProfile
                : center.page === "bluetooth" ? I18n.strings.bluetooth
                : center.page === "wifi" ? I18n.strings.wifi : I18n.strings.network
        }
    }
    Loader {
        Layout.fillWidth: true
        active: center.visible
        sourceComponent: center.page === "wifi" ? wifiPage
            : center.page === "network" ? networkPage
            : center.page === "bluetooth" ? bluetoothPage
            : center.page === "focus" ? focusPage
            : center.page === "nightlight" ? nightLightPage
            : center.page === "power" ? powerProfilePage
            : center.page === "sound" ? soundPage : overviewPage
    }

    Component { id: wifiPage; WifiPage { onDismissRequested: center.close() } }
    Component {
        id: networkPage
        NetworkPage {
            onWifiRequested: center.page = "wifi"
            onDismissRequested: center.close()
        }
    }
    Component { id: bluetoothPage; BluetoothPage { onDismissRequested: center.close() } }
    Component { id: focusPage; FocusPage { onDismissRequested: center.close() } }
    Component { id: nightLightPage; NightLightPage { onDismissRequested: center.close() } }
    Component { id: powerProfilePage; PowerProfilePage { onDismissRequested: center.close() } }
    Component { id: soundPage; SoundPage {} }

    Component {
        id: overviewPage
        ColumnLayout {
            spacing: 7
            RowLayout {
                Layout.fillWidth: true
                Tile {
                    text: NetworkStatus.networkIcon === "wired" ? I18n.strings.wiredNetwork
                        : NetworkStatus.wifi ? I18n.strings.wifi : I18n.strings.network
                    detail: NetworkStatus.detailPage === "network" ? I18n.networkName(NetworkStatus.networkName, NetworkStatus.networkIcon)
                        : !NetworkStatus.wifiAvailable ? I18n.strings.wifiBlockedShort
                        : !NetworkStatus.wifiOn ? I18n.strings.offState
                        : NetworkStatus.wifiNetwork?.name || I18n.strings.disconnected
                    opensPage: true
                    onClicked: center.page = NetworkStatus.detailPage
                }
                Tile {
                    visible: !!BluetoothService.adapter
                    text: I18n.strings.bluetooth
                    detail: BluetoothService.radioOn
                        ? (BluetoothService.devices.find(device => device.connected)?.name || I18n.strings.onState)
                        : I18n.strings.offState
                    opensPage: true
                    onClicked: center.page = "bluetooth"
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Tile {
                    text: I18n.strings.focusMode
                    detail: {
                        if (NotificationService.quiet) {
                            if (NotificationService.quietMode === "indefinite") return I18n.strings.quietUntilOff
                            const until = NotificationService.quietUntil
                            if (until && !isNaN(until.getTime())) {
                                const loc = Qt.locale(I18n.language)
                                return I18n.strings.quietUntilTime.arg(until.toLocaleTimeString(loc, loc.timeFormat(Locale.ShortFormat)))
                            }
                            return I18n.strings.onState
                        }
                        return NotificationService.dnd ? I18n.strings.onState : I18n.strings.offState
                    }
                    engaged: NotificationService.dnd
                    opensPage: true
                    onClicked: center.page = "focus"
                }
                Tile {
                    text: I18n.strings.keepAwake
                    detail: KeepAwake.pending ? I18n.strings.keepAwakeChanging
                        : KeepAwake.failed ? I18n.strings.keepAwakeFailed
                        : KeepAwake.active ? I18n.strings.onState : I18n.strings.offState
                    engaged: KeepAwake.active
                    enabled: !KeepAwake.pending
                    onClicked: KeepAwake.toggle(I18n.strings.keepAwake)
                }
            }
            RowLayout {
                Layout.fillWidth: true
                visible: HardwareControls.nightLightAvailable || HardwareControls.powerProfilesAvailable
                Tile {
                    visible: HardwareControls.nightLightAvailable
                    text: I18n.strings.nightLight
                    detail: HardwareControls.nightLightEnabled
                        ? I18n.strings.temperatureKelvin.arg(HardwareControls.nightLightCurrentTemperature)
                        : I18n.strings.offState
                    engaged: HardwareControls.nightLightEnabled
                    opensPage: true
                    onClicked: center.page = "nightlight"
                }
                Tile {
                    visible: HardwareControls.powerProfilesAvailable
                    text: I18n.strings.powerProfile
                    detail: HardwareControls.powerProfile === "power-saver" ? I18n.strings.powerProfileSaver
                        : HardwareControls.powerProfile === "performance" ? I18n.strings.powerProfilePerformance
                        : HardwareControls.powerProfile === "balanced" ? I18n.strings.powerProfileBalanced
                        : HardwareControls.powerProfile
                    engaged: HardwareControls.powerProfile === "performance" || HardwareControls.powerProfile === "power-saver"
                    opensPage: true
                    onClicked: center.page = "power"
                }
            }
            Repeater {
                id: outputs
                model: SystemStatus.brightness.displays
                LevelSlider {
                    required property string displayName
                    required property string label
                    required property int index
                    required property int brightness
                    required property int maxBrightness
                    Layout.fillWidth: true
                    title: [I18n.strings.brightness, label].filter(Boolean).join(" · ") + (outputs.count > 1 ? " " + (index + 1) : "")
                    maximum: maxBrightness
                    value: brightness
                    onMoved: value => SystemStatus.setBrightness(displayName, Math.round(value))
                }
            }
            LevelSlider {
                visible: HardwareControls.kbdBacklightAvailable && HardwareControls.kbdBacklightMax > 0
                Layout.fillWidth: true
                title: I18n.strings.keyboardBacklight
                maximum: Math.max(1, HardwareControls.kbdBacklightMax)
                stepSize: 1
                value: HardwareControls.kbdBacklightBrightness
                onMoved: value => HardwareControls.setKbdBacklight(Math.round(value))
            }
            VolumeControl { Layout.fillWidth: true }
            Tile {
                text: I18n.strings.controlCenterSound
                detail: AudioService.soundOutputName || I18n.strings.noSoundOutput
                opensPage: true
                onClicked: center.page = "sound"
            }
            MediaPlayerCard {
                Layout.fillWidth: true
                visible: Mpris.players.values.length > 0
            }
            ShellMenuItem {
                Layout.fillWidth: true
                text: I18n.strings.displaySettings
                standalone: true
                onTriggered: { center.close(); SystemStatus.settings("kcm_kscreen") }
            }
            ShellMenuItem {
                Layout.fillWidth: true
                text: I18n.strings.soundSettings
                standalone: true
                onTriggered: { center.close(); SystemStatus.settings("kcm_pulseaudio") }
            }
        }
    }
}
