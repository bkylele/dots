import QtQuick
import qs.services
import qs.modules.dashboard

DashboardAction {
    hasDetails: true
    icon: "vpn"
    label: "Tailscale"
    active: Dashboard.vpnRunning
    disabled: Dashboard.vpnBusy
    busy: Dashboard.vpnBusy
    onTriggered: Dashboard.toggleVpn()
    onInspected: Dashboard.setDetail("vpn")
}
