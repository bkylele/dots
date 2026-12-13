import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.components
import qs.services

Item {
    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spacing.sm

        RowLayout {
            Layout.fillWidth: true
            IconButton { icon: "chevron_left"; onClicked: Dashboard.closeDetail() }
            StyledText { text: "Tailscale"; font.weight: Font.DemiBold; Layout.fillWidth: true }
            IconButton { icon: "refresh"; disabled: Dashboard.vpnBusy; onClicked: Dashboard.refreshVpn() }
            Toggle { checked: Dashboard.vpnRunning; disabled: Dashboard.vpnBusy; onToggled: Dashboard.toggleVpn() }
        }

        StyledText {
            Layout.fillWidth: true
            text: Dashboard.vpnError || (Dashboard.vpnNeedsLogin ? "Sign in to Tailscale"
                  : Dashboard.vpnRunning ? (Dashboard.selfName || "Connected") : Dashboard.backendState || "Tailscale unavailable")
            color: Dashboard.vpnError ? Theme.color.danger : Theme.color.textDim
            font.pixelSize: Theme.font.xs
        }

        ListView {
            id: peers
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 2
            model: Dashboard.peers
            delegate: StyledRect {
                required property var modelData
                width: peers.width
                height: 46
                radius: Theme.radius.md
                color: "transparent"
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.sm
                    anchors.rightMargin: Theme.spacing.sm
                    Icon { name: modelData.online ? "circle" : "circle_outline"; color: modelData.online ? Theme.color.accent : Theme.color.textDim; size: Theme.font.xs }
                    StyledText { Layout.fillWidth: true; text: modelData.host; elide: Text.ElideRight; color: modelData.online ? Theme.color.text : Theme.color.textDim }
                    StyledText { text: modelData.isExitNode ? "exit node" : modelData.route; color: Theme.color.textDim; font.pixelSize: Theme.font.xs }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: Dashboard.peers.length === 0
            horizontalAlignment: Text.AlignHCenter
            text: Dashboard.vpnNeedsLogin ? "No peers until you sign in" : Dashboard.vpnRunning ? "No peers found" : "Turn on Tailscale to connect"
            color: Theme.color.textDim
            font.pixelSize: Theme.font.xs
        }
    }
}
