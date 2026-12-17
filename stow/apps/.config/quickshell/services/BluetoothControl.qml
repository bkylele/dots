pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.services

// The default Bluetooth adapter and its paired devices, with guarded toggles.
// (Not named "Bluetooth": that is Quickshell's own singleton.)
Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: adapter?.enabled ?? false
    readonly property var pairedDevices: Bluetooth.devices.values.filter(device => device.paired)

    function toggle(): void {
        if (!Exec.allowed("toggle Bluetooth"))
            return;
        if (adapter)
            adapter.enabled = !adapter.enabled;
    }

    function toggleDevice(device: var): void {
        if (!Exec.allowed("change Bluetooth device state"))
            return;
        if (device.connected)
            device.disconnect();
        else
            device.connect();
    }
}
