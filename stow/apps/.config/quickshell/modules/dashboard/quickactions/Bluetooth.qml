import QtQuick
import qs.services
import qs.modules.dashboard

DashboardAction {
    hasDetails: true
    icon: BluetoothControl.enabled ? "bluetooth" : "bluetooth_off"
    label: "Bluetooth"
    active: BluetoothControl.enabled
    disabled: !BluetoothControl.available
    onTriggered: BluetoothControl.toggle()
    onInspected: Dashboard.setDetail("bluetooth")
}
