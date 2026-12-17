pragma ComponentBehavior: Bound

import QtQuick
import qs.theme
import qs.components
import qs.services
import qs.modules.dashboard

// Detail page: Tailscale state and peers.
DetailPage {
    title: "Tailscale"
    status: Tailscale.error || (Tailscale.needsLogin ? "Sign in to Tailscale"
        : Tailscale.running ? (Tailscale.selfName || "Connected") : Tailscale.backendState || "Tailscale unavailable")
    statusIsError: Tailscale.error !== ""
    model: Tailscale.peers
    emptyText: Tailscale.peers.length > 0 ? ""
        : Tailscale.needsLogin ? "No peers until you sign in"
        : Tailscale.running ? "No peers found" : "Turn on Tailscale to connect"

    // Poll fast while this page is open.
    Ref { service: Tailscale; counter: "detailRefs" }

    IconButton {
        icon: "refresh"
        disabled: Tailscale.busy
        Accessible.name: qsTr("Refresh")
        onClicked: Tailscale.refresh()
    }

    Toggle {
        checked: Tailscale.running
        disabled: Tailscale.busy
        onToggled: Tailscale.toggle()
    }

    delegate: DetailRow {
        required property var modelData

        icon: modelData.online ? "circle" : "circle_outline"
        iconColor: modelData.online ? Theme.color.accent : Theme.color.textDim
        iconSize: Theme.font.xs
        title: modelData.host
        titleColor: modelData.online ? Theme.color.text : Theme.color.textDim
        detail: modelData.isExitNode ? "exit node" : modelData.route
        interactive: false
    }
}
