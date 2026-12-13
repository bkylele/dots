import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import qs.theme
import qs.components
import qs.services

Item {
    id: root

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spacing.sm

        RowLayout {
            Layout.fillWidth: true
            IconButton { icon: "chevron_left"; onClicked: Dashboard.closeDetail() }
            StyledText { text: "Wi-Fi networks"; font.weight: Font.DemiBold; Layout.fillWidth: true }
            IconButton { icon: "wifi_refresh"; onClicked: Dashboard.recomputeNetworks() }
        }

        StyledText {
            Layout.fillWidth: true
            text: Dashboard.wifiError || (Dashboard.wifiPhase === "connecting" ? "Connecting…" :
                  Networking.wifiEnabled ? "Choose a network" : "Wi-Fi is turned off")
            color: Dashboard.wifiError ? Theme.color.danger : Theme.color.textDim
            font.pixelSize: Theme.font.xs
            elide: Text.ElideRight
        }

        ListView {
            id: networks
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            spacing: 2
            model: Dashboard.orderedNetworks

            delegate: StyledRect {
                id: row
                required property var modelData
                required property int index
                readonly property bool selected: Dashboard.activeNetwork === modelData
                readonly property bool askPassword: selected && Dashboard.wifiPhase === "needsPsk"
                readonly property bool connecting: selected && Dashboard.wifiPhase === "connecting"
                width: networks.width
                height: askPassword ? 82 : 48
                radius: Theme.radius.md
                color: selected ? Theme.color.cardHigh : "transparent"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.sm
                    anchors.rightMargin: Theme.spacing.sm
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: !row.askPassword
                        Icon {
                            name: Dashboard.signalBucket(row.modelData.signalStrength) >= 3 ? "wifi_strength_3" : "wifi_strength_1"
                            color: row.modelData.connected ? Theme.color.primary : Theme.color.textMuted
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            StyledText { text: row.modelData.name; font.pixelSize: Theme.font.sm; elide: Text.ElideRight; Layout.fillWidth: true }
                            StyledText {
                                text: row.connecting ? "Connecting…" : row.modelData.connected ? "Connected"
                                     : row.modelData.known ? "Saved" : Dashboard.isSecured(row.modelData.security) ? "Secured" : "Open"
                                color: Theme.color.textDim
                                font.pixelSize: Theme.font.xs
                            }
                        }
                        Icon { name: "check"; visible: row.modelData.connected; color: Theme.color.accent }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: row.askPassword
                        TextField {
                            id: psk
                            Layout.fillWidth: true
                            placeholder: `Password for ${row.modelData.name}`
                            password: true
                            text: Dashboard.pskText
                            onTextChanged: Dashboard.pskText = text
                            onAccepted: Dashboard.submitPsk()
                            Component.onCompleted: input.inputMethodHints = Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                        }
                        IconButton { icon: "check"; onClicked: Dashboard.submitPsk() }
                    }
                }

                StateLayer {
                    anchors.fill: parent
                    disabled: row.askPassword || row.connecting
                    onClicked: Dashboard.activateNetwork(row.modelData)
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: Dashboard.orderedNetworks.length === 0
            horizontalAlignment: Text.AlignHCenter
            text: !Networking.wifiHardwareEnabled ? "Wi-Fi blocked by hardware"
                : !Networking.wifiEnabled ? "Turn on Wi-Fi to see nearby networks"
                : Dashboard.wifiDevice === null ? "No Wi-Fi device" : "Scanning for networks…"
            color: Theme.color.textDim
            font.pixelSize: Theme.font.xs
        }
    }
}
