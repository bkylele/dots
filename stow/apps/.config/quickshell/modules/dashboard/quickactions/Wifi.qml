import QtQuick
import Quickshell.Networking
import qs.services
import qs.modules.dashboard

DashboardAction {
    hasDetails: true
    icon: Networking.wifiEnabled ? "wifi" : "wifi_off"
    label: "Wi-Fi"
    active: Networking.wifiEnabled
    disabled: !Networking.wifiHardwareEnabled
    onTriggered: Dashboard.toggleWifi()
    onInspected: Dashboard.setDetail("wifi")
}
