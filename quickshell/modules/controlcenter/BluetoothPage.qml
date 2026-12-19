import QtQuick
import Quickshell
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.design
import qs.i18n
import qs.services

ColumnLayout {
    id: page

    signal dismissRequested()

    readonly property BluetoothAdapter adapter: BluetoothService.adapter
    readonly property bool blocked: BluetoothService.blocked
    readonly property bool powerChanging: BluetoothService.powerChanging
    readonly property bool radioOn: BluetoothService.radioOn
    readonly property var devices: BluetoothService.devices
    spacing: 4

    function openSettings() {
        dismissRequested();
        SystemStatus.settings("kcm_bluetooth");
    }

    ConnectivityHeader {
        id: bluetoothHeader
        Layout.fillWidth: true
        label: I18n.strings.bluetooth
        toggleEnabled: !!page.adapter && !page.blocked && !page.powerChanging
        checked: page.radioOn
        onToggled: checked => {
            if (page.adapter)
                page.adapter.enabled = checked;
            bluetoothHeader.checked = Qt.binding(() => page.radioOn)
        }
        status: !page.adapter ? I18n.strings.bluetoothUnavailable
            : page.blocked ? I18n.strings.bluetoothBlocked
            : page.adapter.state === BluetoothAdapterState.Enabling ? I18n.strings.bluetoothTurningOn
            : page.adapter.state === BluetoothAdapterState.Disabling ? I18n.strings.bluetoothTurningOff
            : !page.radioOn ? I18n.strings.bluetoothTurnedOff
            : !page.devices.length ? I18n.strings.bluetoothNoDevices : ""
    }

    Repeater {
        model: ScriptModel { values: Array.from(page.devices) }

        ShellActionRow {
            required property BluetoothDevice modelData

            readonly property bool changing: BluetoothService.pendingDevice === modelData || modelData.state === BluetoothDeviceState.Connecting
                || modelData.state === BluetoothDeviceState.Disconnecting
            readonly property bool leaving: modelData.state === BluetoothDeviceState.Disconnecting
                || (BluetoothService.pendingDevice === modelData && !BluetoothService.connecting)

            text: modelData.name || modelData.address
            selected: modelData.connected
            leadingSymbol: "bluetooth"
            leadingActive: modelData.connected
            enabled: page.radioOn && !page.powerChanging && !BluetoothService.pendingDevice && !changing && !modelData.blocked
            detail: modelData.blocked ? I18n.strings.bluetoothDeviceBlocked
                : changing ? (leaving ? I18n.strings.disconnecting : I18n.strings.connecting)
                : selected ? I18n.strings.connected : I18n.strings.disconnected
            actionLabel: changing || modelData.blocked ? "" : selected ? I18n.strings.disconnectAction : I18n.strings.connectAction
            onClicked: BluetoothService.changeConnection(modelData)
        }
    }

    ShellStatusText {
        text: I18n.operationError(BluetoothService.error, BluetoothService.errorSubject)
        color: Theme.palette.text.label
    }

    ShellActionRow {
        text: page.adapter ? I18n.strings.bluetoothPairNew : I18n.strings.bluetoothSettings
        onClicked: page.openSettings()
    }
}
