import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import qs.design
import qs.i18n
import qs.services

ColumnLayout {
    id: page

    signal dismissRequested()

    readonly property WifiDevice device: NetworkStatus.wifi
    readonly property bool radioAvailable: NetworkStatus.wifiAvailable
    readonly property bool radioOn: NetworkStatus.wifiOn
    readonly property var networks: NetworkStatus.networks
    readonly property WifiNetwork passwordNetwork: NetworkStatus.passwordNetwork
    readonly property string statusMessage: !device ? I18n.strings.wifiUnavailable
        : !radioAvailable ? I18n.strings.wifiBlocked
        : !radioOn ? I18n.strings.wifiTurnedOff
        : !networks.length && !NetworkStatus.wifiScanning ? I18n.strings.wifiNoNetworks : ""

    property WifiNetwork confirmNetwork: null
    spacing: 4

    Timer {
        id: disconnectConfirmation
        interval: Theme.delay.confirm
        onTriggered: page.confirmNetwork = null
    }
    onRadioOnChanged: confirmNetwork = null

    function openSettings() {
        dismissRequested();
        SystemStatus.settings("kcm_networkmanagement");
    }

    function cancelPassword() {
        NetworkStatus.passwordNetwork = null
        page.forceActiveFocus(Qt.ShortcutFocusReason)
    }

    function submitPassword() {
        if (radioOn && passwordNetwork && password.text.length > 0)
            NetworkStatus.startOperation(passwordNetwork, password.text);
    }

    onPasswordNetworkChanged: {
        password?.clear();
        if (passwordNetwork) password?.forceActiveFocus();
    }
    Component.onCompleted: {
        NetworkStatus.openWifiPage();
        if (passwordNetwork) password.forceActiveFocus();
    }
    Component.onDestruction: NetworkStatus.closeWifiPage()

    ConnectivityHeader {
        id: wifiHeader
        Layout.fillWidth: true
        label: I18n.strings.wifi
        toggleEnabled: page.radioAvailable
        checked: page.radioOn
        status: page.statusMessage
        statusVisible: !page.passwordNetwork
        onToggled: checked => {
            Networking.wifiEnabled = checked
            wifiHeader.checked = Qt.binding(() => page.radioOn)
        }
    }

    Repeater {
        // The list is rebuilt on every signal tick; ScriptModel keeps the rows that stay.
        model: ScriptModel { values: Array.from(page.networks) }

        ShellActionRow {
            required property WifiNetwork modelData

            readonly property bool changing: NetworkStatus.pendingNetwork === modelData || modelData.stateChanging
            readonly property bool leaving: modelData.state === ConnectionState.Disconnecting
                || (NetworkStatus.pendingNetwork === modelData && NetworkStatus.disconnecting)

            visible: !page.passwordNetwork
            text: modelData.name
            selected: modelData.connected
            leadingSymbol: "wifi"
            leadingActive: modelData.connected
            trailingSymbol: modelData.security !== WifiSecurityType.Open ? "lock" : ""
            enabled: page.radioOn && !NetworkStatus.pendingNetwork && !modelData.stateChanging
            detail: changing ? (leaving ? I18n.strings.disconnecting : I18n.strings.connecting)
                : selected ? (page.confirmNetwork === modelData ? I18n.strings.disconnectConfirm : I18n.strings.connected)
                : modelData.known ? I18n.strings.wifiKnown
                : modelData.security === WifiSecurityType.Open ? I18n.strings.wifiOpen : I18n.strings.wifiSecured
            actionLabel: changing ? "" : selected ? I18n.strings.disconnectAction
                : modelData.known || NetworkStatus.hasPersonalSecurity(modelData) || modelData.security === WifiSecurityType.Open
                    ? I18n.strings.connectAction : I18n.strings.openNetworkSettings
            onClicked: {
                if (modelData.connected && page.confirmNetwork !== modelData) {
                    page.confirmNetwork = modelData
                    disconnectConfirmation.restart()
                    return
                }
                page.confirmNetwork = null
                disconnectConfirmation.stop()
                if (!NetworkStatus.pick(modelData)) page.openSettings()
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        visible: !!page.passwordNetwork
        spacing: 4
        Keys.onEscapePressed: page.cancelPassword()

        ShellText {
            Layout.fillWidth: true
            text: I18n.strings.wifiPasswordFor.arg(page.passwordNetwork?.name ?? "")
            elide: Text.ElideRight
            role: ShellText.Supporting
        }

        ShellTextField {
            id: password
            Layout.fillWidth: true
            placeholderText: I18n.strings.wifiPassword
            Accessible.name: placeholderText
            echoMode: TextInput.Password
            inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
            onAccepted: page.submitPassword()
            Keys.onEscapePressed: page.cancelPassword()
        }

        RowLayout {
            Layout.fillWidth: true

            CapsuleButton {
                text: I18n.strings.cancel
                onClicked: page.cancelPassword()
            }

            CapsuleButton {
                text: I18n.strings.connectAction
                enabled: !!page.passwordNetwork && !page.passwordNetwork.stateChanging && password.text.length > 0
                onClicked: page.submitPassword()
            }
        }
    }

    ShellStatusText {
        text: I18n.operationError(NetworkStatus.error, NetworkStatus.errorSubject)
        color: Theme.palette.text.label
    }

    ShellActionRow {
        visible: page.radioOn && !page.passwordNetwork
        enabled: !NetworkStatus.wifiScanning && !NetworkStatus.pendingNetwork
        text: NetworkStatus.wifiScanning ? I18n.strings.wifiScanRequested : I18n.strings.wifiScan
        onClicked: NetworkStatus.scanWifi()
    }

    ShellActionRow {
        text: I18n.strings.networkSettings
        onClicked: page.openSettings()
    }
}
