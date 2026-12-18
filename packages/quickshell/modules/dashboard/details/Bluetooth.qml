pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Bluetooth
import qs.theme
import qs.components
import qs.services
import qs.modules.dashboard

// Detail page: paired Bluetooth devices, tap to connect or disconnect.
DetailPage {
    title: "Bluetooth devices"
    model: BluetoothControl.pairedDevices
    emptyText: !BluetoothControl.available ? "No Bluetooth adapter"
        : !BluetoothControl.enabled ? "Bluetooth is turned off"
        : BluetoothControl.pairedDevices.length === 0 ? "No paired devices" : ""

    IconButton {
        icon: BluetoothControl.enabled ? "bluetooth" : "bluetooth_off"
        active: BluetoothControl.enabled
        disabled: !BluetoothControl.available
        Accessible.name: qsTr("Toggle Bluetooth")
        onClicked: BluetoothControl.toggle()
    }

    delegate: DetailRow {
        required property var modelData

        icon: modelData.connected ? "bluetooth_connect" : "bluetooth"
        iconColor: modelData.connected ? Theme.color.accent : Theme.color.textMuted
        title: modelData.name || modelData.deviceName
        detail: modelData.batteryAvailable ? `${Math.round(modelData.battery * 100)}%` : ""
        checked: modelData.connected
        highlighted: modelData.connected
        interactive: BluetoothControl.enabled
            && modelData.state !== BluetoothDeviceState.Connecting
            && modelData.state !== BluetoothDeviceState.Disconnecting
        onClicked: BluetoothControl.toggleDevice(modelData)
    }
}
