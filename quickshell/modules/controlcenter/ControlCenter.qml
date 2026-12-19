import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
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
    dense: false
    scrollable: true
    preferredWidth: 326
    maxContentHeight: 540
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

    component BentoCard: Rectangle {
        radius: Theme.radius.popover
        color: Theme.materials.bentoCardFill
        border.width: 1
        border.color: Theme.palette.state.border
    }

    component CircleToggle: Item {
        id: circle
        required property string symbol
        property bool active: false
        property color activeColor: Theme.palette.control.accent
        property bool clickable: false
        property string accessibleName: ""
        signal triggered()

        implicitWidth: 28
        implicitHeight: 28

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: circle.active ? circle.activeColor : Theme.materials.floatingControlFill
            border.width: circle.active ? 0 : 1
            border.color: Theme.palette.state.border

            StatusSymbol {
                anchors.centerIn: parent
                symbol: circle.symbol
                scale: 0.84
                color: circle.active ? Theme.palette.selection.foreground : Theme.palette.text.label
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: circle.clickable
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: circle.triggered()
        }
    }

    component ConnectivityRow: Item {
        id: connRow
        required property string title
        required property string detail
        required property string symbol
        property bool active: false
        property color activeColor: Theme.palette.control.accent
        property bool canQuickToggle: false
        signal quickToggled()
        signal opened()

        Layout.fillWidth: true
        implicitHeight: 36

        Rectangle {
            anchors.fill: parent
            radius: Theme.radius.row
            color: rowHover.hovered ? Theme.palette.state.hover : "transparent"
        }

        HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }

        MouseArea {
            anchors.fill: parent
            onClicked: connRow.opened()
        }

        RowLayout {
            anchors { fill: parent; leftMargin: Theme.space.xs; rightMargin: Theme.space.xs }
            spacing: Theme.space.m

            CircleToggle {
                symbol: connRow.symbol
                active: connRow.active
                activeColor: connRow.activeColor
                clickable: connRow.canQuickToggle
                onTriggered: connRow.quickToggled()
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 0

                ShellText {
                    Layout.fillWidth: true
                    text: connRow.title
                    role: ShellText.Section
                    elide: Text.ElideRight
                }

                ShellText {
                    Layout.fillWidth: true
                    text: connRow.detail
                    role: ShellText.Caption
                    color: Theme.palette.text.secondaryLabel
                    elide: Text.ElideRight
                }
            }
        }
    }

    component SquareTile: BentoCard {
        id: sqTile
        required property string title
        required property string detail
        required property string symbol
        property bool active: false
        property color activeColor: Theme.palette.control.accent
        property bool interactive: true
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 70

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: sqHover.hovered && sqTile.interactive ? Theme.palette.state.hover : "transparent"
        }

        HoverHandler { id: sqHover; cursorShape: sqTile.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor }
        MouseArea {
            anchors.fill: parent
            enabled: sqTile.interactive
            onClicked: sqTile.clicked()
        }

        ColumnLayout {
            anchors { fill: parent; margins: Theme.space.m }
            spacing: Theme.space.xs

            CircleToggle {
                Layout.alignment: Qt.AlignHCenter
                symbol: sqTile.symbol
                active: sqTile.active
                activeColor: sqTile.activeColor
            }

            ShellText {
                Layout.fillWidth: true
                text: sqTile.title
                role: ShellText.Caption
                font.weight: Theme.type.weight.semibold
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }

            ShellText {
                Layout.fillWidth: true
                visible: text.length > 0
                text: sqTile.detail
                role: ShellText.Caption
                color: Theme.palette.text.secondaryLabel
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }
        }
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
            spacing: Theme.space.m

            RowLayout {
                visible: CaptureActivity.active
                Layout.alignment: Qt.AlignHCenter
                spacing: Theme.space.s

                readonly property bool isScreen: CaptureActivity.details.screen.length > 0
                readonly property bool isCamera: CaptureActivity.details.camera.length > 0
                readonly property string captureApps: [
                    ...CaptureActivity.details.screen,
                    ...CaptureActivity.details.camera,
                    ...CaptureActivity.details.microphone
                ].filter(Boolean).join(", ")

                Rectangle {
                    width: 20
                    height: 20
                    radius: height / 2
                    color: parent.isScreen ? Theme.palette.system.blue
                        : parent.isCamera ? Theme.palette.system.green : Theme.palette.system.orange

                    StatusSymbol {
                        anchors.centerIn: parent
                        scale: 0.72
                        symbol: parent.parent.isScreen ? "screenCapture"
                            : parent.parent.isCamera ? "camera" : "microphone"
                        color: Theme.palette.selection.foreground
                    }
                }

                ShellText {
                    text: parent.captureApps || (parent.isScreen ? I18n.strings.captureScreen
                        : parent.isCamera ? I18n.strings.captureCamera : I18n.strings.captureMicrophone)
                    role: ShellText.Section
                    elide: Text.ElideRight
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space.m

                BentoCard {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.fillHeight: true
                    implicitHeight: connectivityCol.implicitHeight + Theme.space.m * 2

                    ColumnLayout {
                        id: connectivityCol
                        anchors { fill: parent; margins: Theme.space.m }
                        spacing: Theme.space.s

                        ConnectivityRow {
                            title: NetworkStatus.networkIcon === "wired" ? I18n.strings.wiredNetwork
                                : NetworkStatus.wifi ? I18n.strings.wifi : I18n.strings.network
                            detail: NetworkStatus.detailPage === "network" ? I18n.networkName(NetworkStatus.networkName, NetworkStatus.networkIcon)
                                : !NetworkStatus.wifiAvailable ? I18n.strings.wifiBlockedShort
                                : !NetworkStatus.wifiOn ? I18n.strings.offState
                                : NetworkStatus.wifiNetwork?.name || I18n.strings.disconnected
                            symbol: NetworkStatus.networkIcon === "wired" ? "wired" : "wifi"
                            active: NetworkStatus.networkIcon === "wired" || (NetworkStatus.wifiOn && !!NetworkStatus.wifiNetwork)
                            canQuickToggle: !!NetworkStatus.wifi && NetworkStatus.wifiAvailable
                            onQuickToggled: Networking.wifiEnabled = !NetworkStatus.wifiOn
                            onOpened: center.page = NetworkStatus.detailPage
                        }

                        ConnectivityRow {
                            visible: !!BluetoothService.adapter
                            title: I18n.strings.bluetooth
                            detail: BluetoothService.radioOn
                                ? (BluetoothService.devices.find(device => device.connected)?.name || I18n.strings.onState)
                                : I18n.strings.offState
                            symbol: "bluetooth"
                            active: BluetoothService.radioOn
                            canQuickToggle: !!BluetoothService.adapter && !BluetoothService.blocked && !BluetoothService.powerChanging
                            onQuickToggled: {
                                if (BluetoothService.adapter) BluetoothService.adapter.enabled = !BluetoothService.radioOn
                            }
                            onOpened: center.page = "bluetooth"
                        }

                        ConnectivityRow {
                            visible: HardwareControls.powerProfilesAvailable
                            title: I18n.strings.powerProfile
                            detail: HardwareControls.powerProfile === "power-saver" ? I18n.strings.powerProfileSaver
                                : HardwareControls.powerProfile === "performance" ? I18n.strings.powerProfilePerformance
                                : HardwareControls.powerProfile === "balanced" ? I18n.strings.powerProfileBalanced
                                : HardwareControls.powerProfile
                            symbol: "power"
                            active: HardwareControls.powerProfile === "performance" || HardwareControls.powerProfile === "power-saver"
                            activeColor: HardwareControls.powerProfile === "performance" ? Theme.palette.system.orange : Theme.palette.system.green
                            onOpened: center.page = "power"
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    spacing: Theme.space.m

                    BentoCard {
                        id: focusCard
                        Layout.fillWidth: true
                        implicitHeight: 56

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: focusHover.hovered ? Theme.palette.state.hover : "transparent"
                        }
                        HoverHandler { id: focusHover; cursorShape: Qt.PointingHandCursor }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: center.page = "focus"
                        }

                        RowLayout {
                            anchors { fill: parent; leftMargin: Theme.space.m; rightMargin: Theme.space.m }
                            spacing: Theme.space.m

                            CircleToggle {
                                symbol: "moon"
                                active: NotificationService.dnd
                                activeColor: Theme.palette.system.indigo
                                clickable: true
                                onTriggered: NotificationService.toggleQuiet()
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: 0

                                ShellText {
                                    Layout.fillWidth: true
                                    text: I18n.strings.focusMode
                                    role: ShellText.Section
                                    elide: Text.ElideRight
                                }

                                ShellText {
                                    Layout.fillWidth: true
                                    visible: NotificationService.dnd
                                    text: {
                                        if (NotificationService.quiet) {
                                            if (NotificationService.quietMode === "indefinite") return I18n.strings.quietUntilOff
                                            const until = NotificationService.quietUntil
                                            if (until && !isNaN(until.getTime())) {
                                                const loc = Qt.locale(I18n.language)
                                                return I18n.strings.quietUntilTime.arg(until.toLocaleTimeString(loc, loc.timeFormat(Locale.ShortFormat)))
                                            }
                                            return I18n.strings.onState
                                        }
                                        return I18n.strings.onState
                                    }
                                    role: ShellText.Caption
                                    color: Theme.palette.text.secondaryLabel
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.space.m

                        SquareTile {
                            visible: HardwareControls.nightLightAvailable
                            title: I18n.strings.nightLight
                            detail: HardwareControls.nightLightEnabled
                                ? I18n.strings.temperatureKelvin.arg(HardwareControls.nightLightCurrentTemperature)
                                : I18n.strings.offState
                            symbol: "brightness"
                            active: HardwareControls.nightLightEnabled
                            activeColor: Theme.palette.system.orange
                            onClicked: center.page = "nightlight"
                        }

                        SquareTile {
                            title: I18n.strings.keepAwake
                            detail: KeepAwake.pending ? I18n.strings.keepAwakeChanging
                                : KeepAwake.failed ? I18n.strings.keepAwakeFailed
                                : KeepAwake.active ? I18n.strings.onState : I18n.strings.offState
                            symbol: "keepAwake"
                            active: KeepAwake.active
                            interactive: !KeepAwake.pending
                            onClicked: KeepAwake.toggle(I18n.strings.keepAwake)
                        }
                    }
                }
            }

            BentoCard {
                Layout.fillWidth: true
                visible: outputs.count > 0 || (HardwareControls.kbdBacklightAvailable && HardwareControls.kbdBacklightMax > 0)
                implicitHeight: displayCol.implicitHeight + Theme.space.m * 2

                ColumnLayout {
                    id: displayCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.space.m }
                    spacing: Theme.space.s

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
                            symbol: "brightness"
                            maximum: maxBrightness
                            value: brightness
                            onMoved: value => SystemStatus.setBrightness(displayName, Math.round(value))
                        }
                    }

                    LevelSlider {
                        visible: HardwareControls.kbdBacklightAvailable && HardwareControls.kbdBacklightMax > 0
                        Layout.fillWidth: true
                        title: I18n.strings.keyboardBacklight
                        symbol: "keyboard"
                        maximum: Math.max(1, HardwareControls.kbdBacklightMax)
                        stepSize: 1
                        value: HardwareControls.kbdBacklightBrightness
                        onMoved: value => HardwareControls.setKbdBacklight(Math.round(value))
                    }
                }
            }

            BentoCard {
                Layout.fillWidth: true
                implicitHeight: soundCol.implicitHeight + Theme.space.m * 2

                ColumnLayout {
                    id: soundCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: Theme.space.m }
                    spacing: Theme.space.xs

                    ShellText {
                        Layout.fillWidth: true
                        text: AudioService.audio ? I18n.strings.volumeLevel.arg(AudioService.volume) : I18n.strings.volume
                        role: ShellText.Section
                        elide: Text.ElideRight
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.space.s

                        LevelSlider {
                            Layout.fillWidth: true
                            enabled: !!AudioService.audio
                            symbol: AudioService.volumeIcon
                            accessibleName: I18n.strings.volume
                            maximum: 100
                            stepSize: 1
                            value: AudioService.volume
                            onMoved: value => AudioService.setVolume(value)
                        }

                        CircleToggle {
                            symbol: "soundOutput"
                            active: false
                            clickable: true
                            Accessible.name: I18n.strings.controlCenterSound
                            onTriggered: center.page = "sound"
                        }
                    }
                }
            }

            MediaPlayerCard {
                Layout.fillWidth: true
                visible: Mpris.players.values.length > 0
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.space.s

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
}
