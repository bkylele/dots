import QtQuick
import qs.components
import qs.services
import qs.modules.dashboard

DashboardAction {
    hasDetails: true
    icon: "vpn"
    label: "Tailscale"
    active: Tailscale.running
    disabled: Tailscale.busy
    busy: Tailscale.busy
    onTriggered: Tailscale.toggle()
    onInspected: Dashboard.setDetail("vpn")

    // Poll slowly while this button is on screen.
    Ref { service: Tailscale }
}
