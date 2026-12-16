pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: service

    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter || null
    readonly property bool blocked: adapter?.state === BluetoothAdapterState.Blocked
    readonly property bool powerChanging: adapter?.state === BluetoothAdapterState.Enabling
        || adapter?.state === BluetoothAdapterState.Disabling
    readonly property bool radioOn: adapter?.enabled ?? false
    readonly property list<BluetoothDevice> devices: (radioOn ? adapter.devices.values : [])
        .filter(device => device.paired || device.bonded)
        .sort((a, b) => Number(b.connected) - Number(a.connected) || a.name.localeCompare(b.name))

    property BluetoothDevice pendingDevice: null
    property bool connecting: false
    readonly property string error: operation.error
    readonly property string errorSubject: operation.errorSubject

    function changeConnection(device: BluetoothDevice) {
        if (!radioOn || powerChanging || pendingDevice || device.blocked
            || device.state === BluetoothDeviceState.Connecting || device.state === BluetoothDeviceState.Disconnecting)
            return;
        operation.error = "";
        connecting = !device.connected;
        pendingDevice = device;
        operation.begin(device.name || device.address);
        device.connected = connecting;
    }

    function finishOperation(code: string) {
        pendingDevice = null;
        operation.finish(code);
    }

    function checkOperation() {
        const state = pendingDevice?.state;
        if (state === BluetoothDeviceState.Connected)
            finishOperation(connecting ? "" : "disconnectFailed");
        else if (state === BluetoothDeviceState.Disconnected)
            finishOperation(connecting ? "connectFailed" : "");
    }

    onAdapterChanged: finishOperation("")
    onRadioOnChanged: {
        if (!radioOn)
            finishOperation(pendingDevice ? "connectionUnavailable" : "");
    }
    onDevicesChanged: {
        if (radioOn && operation.running && (!pendingDevice || !devices.includes(pendingDevice)))
            finishOperation("connectionUnavailable");
    }

    OperationTracker {
        id: operation
        onTimedOut: service.finishOperation(service.connecting ? "connectFailed" : "disconnectFailed")
    }

    Connections {
        target: service.pendingDevice

        function onStateChanged() {
            service.checkOperation();
        }
    }

}
