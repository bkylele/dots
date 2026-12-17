pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import qs.theme
import qs.components
import qs.services
import qs.modules.dashboard

// Detail page: nearby Wi-Fi networks, with the password prompt inline.
DetailPage {
    id: root

    title: "Wi-Fi networks"
    status: Wifi.error || (Wifi.phase === "connecting" ? "Connecting…" :
            Networking.wifiEnabled ? "Choose a network" : "Wi-Fi is turned off")
    statusIsError: Wifi.error !== ""
    model: Wifi.networks
    emptyText: Wifi.networks.length > 0 ? ""
        : !Networking.wifiHardwareEnabled ? "Wi-Fi blocked by hardware"
        : !Networking.wifiEnabled ? "Turn on Wi-Fi to see nearby networks"
        : Wifi.device === null ? "No Wi-Fi device" : "Scanning for networks…"

    Ref { service: Wifi }

    IconButton {
        icon: "wifi_refresh"
        Accessible.name: qsTr("Rescan")
        onClicked: Wifi.refresh()
    }

    delegate: DetailRow {
        id: row

        required property var modelData
        readonly property bool selected: Wifi.activeNetwork === modelData
        readonly property bool askPassword: selected && Wifi.phase === "needsPsk"
        readonly property bool connecting: selected && Wifi.phase === "connecting"

        icon: Wifi.signalBucket(modelData.signalStrength) >= 3 ? "wifi_strength_3" : "wifi_strength_1"
        iconColor: modelData.connected ? Theme.color.primary : Theme.color.textMuted
        title: modelData.name
        subtitle: connecting ? "Connecting…" : modelData.connected ? "Connected"
            : modelData.known ? "Saved" : Wifi.isSecured(modelData.security) ? "Secured" : "Open"
        checked: modelData.connected
        highlighted: selected
        interactive: !askPassword && !connecting
        onClicked: Wifi.activate(modelData)

        RowLayout {
            Layout.fillWidth: true
            visible: row.askPassword

            TextField {
                Layout.fillWidth: true
                placeholder: `Password for ${row.modelData.name}`
                password: true
                text: Wifi.psk
                onTextChanged: Wifi.psk = text
                onAccepted: Wifi.submitPsk()
            }

            IconButton {
                icon: "check"
                Accessible.name: qsTr("Connect")
                onClicked: Wifi.submitPsk()
            }
        }
    }
}
