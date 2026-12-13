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
                font.bold: true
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

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            StyledText {
                anchors.centerIn: parent
                text: qsTr("No notifications")
                visible: Notifs.history.length === 0
                color: Theme.color.textMuted
            }

            ListView {
                id: cards

                anchors.fill: parent
                clip: true
                spacing: Theme.spacing.sm
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel {
                    values: Notifs.history
                }

                remove: Transition {
                    NumberAnimation {
                        property: "x"
                        to: cards.width
                        duration: Theme.anim.normal
                        easing.type: Theme.anim.standard
                    }
                }

                removeDisplaced: Transition {
                    NumberAnimation {
                        property: "y"
                        duration: Theme.anim.normal
                        easing.type: Theme.anim.standard
                    }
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
