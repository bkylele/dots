pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.modules.notifications
import qs.services
import qs.theme

Panel {
    id: root

    implicitWidth: Math.min(420, (screen?.width ?? 420) - Theme.spacing.xl * 2)
    implicitHeight: Math.min(520, (screen?.height ?? 520) - Theme.spacing.xl * 2)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacing.lg
        spacing: Theme.spacing.md

        RowLayout {
            StyledText {
                Layout.fillWidth: true
                text: qsTr("Notifications")
                font.pixelSize: Theme.font.lg
                font.weight: Font.DemiBold
            }

            IconButton {
                icon: Notifs.dnd ? "bell_off_outline" : "bell_outline"
                active: Notifs.dnd
                Accessible.name: qsTr("Do not disturb")
                onClicked: Notifs.toggleDnd()
            }

            IconButton {
                icon: "delete_outline"
                disabled: Notifs.history.length === 0
                Accessible.name: qsTr("Clear notification history")
                onClicked: Notifs.clear()
            }
        }

        Divider {
            Layout.fillWidth: true
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Theme.spacing.sm
                opacity: Notifs.history.length === 0 ? 1 : 0
                visible: opacity > 0

                Behavior on opacity {
                    Anim {}
                }

                Icon {
                    Layout.alignment: Qt.AlignHCenter
                    name: "bell_outline"
                    size: Theme.size.icon * 2
                    color: Theme.color.textDim
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: qsTr("No notifications")
                    color: Theme.color.textDim
                }
            }

            NoticeList {
                id: cards

                anchors.fill: parent
                model: ScriptModel {
                    values: Notifs.history
                }

                delegate: NoticeCard {
                    required property var modelData

                    notice: modelData
                    width: cards.width
                    showActions: true
                }
            }
        }
    }
}
