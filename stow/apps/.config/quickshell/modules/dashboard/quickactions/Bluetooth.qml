import QtQuick
import Quickshell.Bluetooth
import qs.services
import qs.modules.dashboard

DashboardAction {
    hasDetails: true
    icon: Bluetooth.defaultAdapter?.enabled ? "bluetooth" : "bluetooth_off"
    label: "Bluetooth"
    active: Bluetooth.defaultAdapter?.enabled ?? false
    disabled: Bluetooth.defaultAdapter === null
    onTriggered: Dashboard.toggleBluetooth()
    onInspected: Dashboard.setDetail("bluetooth")
}
