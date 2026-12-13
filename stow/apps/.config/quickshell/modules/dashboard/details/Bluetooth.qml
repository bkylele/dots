import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.theme
import qs.components
import qs.services

Item {
    id: root
    readonly property var pairedDevices: Bluetooth.devices.values.filter(device => device.paired)
    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spacing.sm

        RowLayout {
            Layout.fillWidth: true
            IconButton { icon: "chevron_left"; onClicked: Dashboard.closeDetail() }
            StyledText { text: "Bluetooth devices"; font.weight: Font.DemiBold; Layout.fillWidth: true }
            IconButton {
                icon: Bluetooth.defaultAdapter?.enabled ? "bluetooth" : "bluetooth_off"
                active: Bluetooth.defaultAdapter?.enabled ?? false
                disabled: Bluetooth.defaultAdapter === null
                onClicked: Dashboard.toggleBluetooth()
            }
        }

        ListView {
            id: devices
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 2
            model: root.pairedDevices
            delegate: StyledRect {
                required property var modelData
                width: devices.width
                height: 48
                radius: Theme.radius.md
                color: modelData.connected ? Theme.color.cardHigh : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.spacing.sm
                    anchors.rightMargin: Theme.spacing.sm
                    Icon { name: modelData.connected ? "bluetooth_connect" : "bluetooth"; color: modelData.connected ? Theme.color.accent : Theme.color.textMuted }
                    StyledText { Layout.fillWidth: true; text: modelData.name || modelData.deviceName; elide: Text.ElideRight }
                    StyledText { text: modelData.batteryAvailable ? `${Math.round(modelData.battery * 100)}%` : ""; color: Theme.color.textDim; font.pixelSize: Theme.font.xs }
                    Icon { name: "check"; visible: modelData.connected; color: Theme.color.accent }
                }
                StateLayer {
                    anchors.fill: parent
                    disabled: !Bluetooth.defaultAdapter?.enabled || modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting
                    onClicked: {
                        if (Exec.dryRun) {
                            console.log("Dashboard: DRY RUN, not changing Bluetooth device state");
                            return;
                        }
                        modelData.connected ? modelData.disconnect() : modelData.connect();
                    }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: Bluetooth.defaultAdapter === null || !Bluetooth.defaultAdapter.enabled || root.pairedDevices.length === 0
            horizontalAlignment: Text.AlignHCenter
            text: Bluetooth.defaultAdapter === null ? "No Bluetooth adapter"
                : !Bluetooth.defaultAdapter.enabled ? "Bluetooth is turned off" : "No paired devices"
            color: Theme.color.textDim
            font.pixelSize: Theme.font.xs
        }
    }
}
