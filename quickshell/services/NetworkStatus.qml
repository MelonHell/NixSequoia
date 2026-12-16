pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: status

    readonly property var devices: Networking.devices.values.filter(d => d.type !== DeviceType.None && d.nmManaged)
    readonly property WifiDevice wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool wifiAvailable: !!wifi && !!Networking.wifiHardwareEnabled
    readonly property bool wifiOn: wifiAvailable && !!Networking.wifiEnabled
    readonly property WifiNetwork wifiNetwork: wifi?.networks.values.find(n => n.connected) ?? null
    // WifiDevice exposes the scanner switch, but no scan completion signal.
    readonly property bool wifiScanning: scanPeriod.running
    readonly property var connected: devices.find(d => SystemState.primary?.interfaces?.includes(d.name))
        ?? (SystemState.primary === null && devices.filter(d => d.connected).length === 1
            ? devices.find(d => d.connected) : null)
    readonly property var network: connected?.networks.values.find(n => n.connected)
    readonly property string networkName: network?.name || SystemState.primary?.name || ""
    readonly property string networkIcon: connected?.type === DeviceType.Wifi
        || SystemState.primary?.type === "802-11-wireless" ? "wifi"
        : connected || SystemState.primary?.type ? "wired" : "offline"
    readonly property string detailPage: networkIcon === "wired" || !wifi ? "network" : "wifi"

    readonly property list<WifiNetwork> networks: (wifiOn ? wifi.networks.values : [])
        .filter(network => network.connected || network.stateChanging || network.signalStrength > 0)
        .sort((a, b) => Number(b.connected) - Number(a.connected)
            || Number(b.known) - Number(a.known) || a.name.localeCompare(b.name))

    property WifiNetwork pendingNetwork: null
    property WifiNetwork passwordNetwork: null
    property bool disconnecting: false
    property bool triedPassword: false
    readonly property string error: operation.error
    readonly property string errorSubject: operation.errorSubject

    function hasPersonalSecurity(network: WifiNetwork): bool {
        return network.security === WifiSecurityType.WpaPsk || network.security === WifiSecurityType.Wpa2Psk
            || network.security === WifiSecurityType.Sae;
    }

    function pick(network: WifiNetwork): bool {
        if (!wifiOn || pendingNetwork || network.stateChanging)
            return true;
        operation.error = "";
        passwordNetwork = null;
        if (network.connected || network.known || network.security === WifiSecurityType.Open) {
            startOperation(network, "");
        } else if (hasPersonalSecurity(network)) {
            passwordNetwork = network;
        } else {
            return false;
        }
        return true;
    }

    function startOperation(network: WifiNetwork, psk: string) {
        if (!wifiOn || pendingNetwork || !network || network.stateChanging || !wifi?.networks.values.includes(network))
            return;
        operation.error = "";
        disconnecting = network.connected;
        triedPassword = psk.length > 0;
        pendingNetwork = network;
        passwordNetwork = null;
        operation.begin(network.name);
        if (disconnecting)
            network.disconnect();
        else if (triedPassword)
            network.connectWithPsk(psk);
        else
            network.connect();
    }

    function finishOperation(code: string) {
        pendingNetwork = null;
        operation.finish(code);
    }

    function reset() {
        passwordNetwork = null;
        finishOperation("");
    }

    function selectedNetworkChanged() {
        if (passwordNetwork && !wifi?.networks.values.includes(passwordNetwork))
            passwordNetwork = null;
        if (wifiOn && operation.running && (!pendingNetwork || !wifi?.networks.values.includes(pendingNetwork)))
            finishOperation("connectionUnavailable");
    }

    onWifiOnChanged: if (!wifiOn) Qt.callLater(reset)
    onWifiChanged: Qt.callLater(reset)
    // Restarting the scanner briefly removes unsaved networks from the native model.
    Connections {
        target: status.wifi?.networks ?? null
        function onValuesChanged() { Qt.callLater(status.selectedNetworkChanged) }
    }

    OperationTracker {
        id: operation
        onTimedOut: status.finishOperation(status.disconnecting ? "disconnectFailed" : "connectFailed")
    }

    Connections {
        target: status.pendingNetwork

        function onStateChanged() {
            const state = status.pendingNetwork?.state;
            if ((status.disconnecting && state === ConnectionState.Disconnected)
                || (!status.disconnecting && state === ConnectionState.Connected))
                status.finishOperation("");
        }

        function onConnectionFailed(reason) {
            const network = status.pendingNetwork;
            if (!network) {
                return;
            } else if (status.disconnecting) {
                status.finishOperation("disconnectFailed");
            } else if ((reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout) && status.hasPersonalSecurity(network)) {
                if (scanner.pages > 0) status.passwordNetwork = network;
                status.finishOperation(status.triedPassword ? "wifiAuthenticationFailed" : "");
            } else {
                status.finishOperation(reason === ConnectionFailReason.WifiNetworkLost ? "connectionUnavailable"
                    : "connectFailed");
            }
        }
    }

    function openWifiPage() {
        scanner.pages++;
    }
    function closeWifiPage() {
        scanner.pages = Math.max(0, scanner.pages - 1);
        // A password prompt must not keep the scanner running after the popup is gone.
        if (scanner.pages === 0) passwordNetwork = null;
    }
    function scanWifi() {
        const device = scanner.device;
        if (!device || scanPeriod.running)
            return;

        // Restart the native scanner. It rate-limits scan requests and shows nearby unsaved networks while enabled.
        device.scannerEnabled = false;
        device.scannerEnabled = true;
        scanPeriod.restart();
    }

    QtObject {
        id: scanner
        property int pages: 0
        readonly property WifiDevice target: (pages > 0 || status.pendingNetwork || status.passwordNetwork) && status.wifiOn ? status.wifi : null
        property WifiDevice device: null

        onTargetChanged: {
            if (device)
                device.scannerEnabled = false;
            device = target;
            scanPeriod.stop();
            if (device) {
                device.scannerEnabled = true;
                scanPeriod.restart();
            }
        }
    }

    Timer {
        id: scanPeriod
        interval: 5000
    }
}
