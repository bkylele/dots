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

    // Apps whose group is expanded: { appName: true }.
    property var expanded: ({})
    // Flat list model: a group header (the app name, a string) followed by that
    // app's notices, newest first; apps ordered by their newest notice. Single
    // notices get no header.
    readonly property var rows: {
        const order = [];
        const byApp = {};
        for (const entry of Notifs.history) {
            if (!(entry.appName in byApp)) {
                byApp[entry.appName] = [];
                order.push(entry.appName);
            }
            byApp[entry.appName].push(entry);
        }
        const out = [];
        for (const app of order) {
            if (byApp[app].length > 1)
                out.push(app);
            out.push(...byApp[app]);
        }
        return out;
    }

    function toggle(app: string): void {
        const next = Object.assign({}, expanded);
        next[app] = !next[app];
        expanded = next;
    }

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
                // Rows carry their own gap so collapsed rows take no space.
                spacing: 0
                model: ScriptModel {
                    values: root.rows
                }

                delegate: Item {
                    id: row

                    required property var modelData
                    readonly property bool isHeader: typeof modelData === "string"
                    readonly property string app: isHeader ? modelData : (modelData?.appName ?? "")
                    readonly property var group: Notifs.history.filter(entry => entry.appName === app)
                    readonly property bool multi: group.length > 1
                    readonly property bool open: root.expanded[app] === true
                    readonly property bool shown: isHeader || !multi || open || group[0] === modelData
                        || (modelData?.removeAfterAnimation ?? false)

                    width: cards.width
                    height: shown ? (isHeader ? header.implicitHeight : card.implicitHeight) + Theme.spacing.sm : 0
                    opacity: shown ? 1 : 0
                    clip: true

                    Behavior on height {
                        Anim {}
                    }

                    Behavior on opacity {
                        Anim {}
                    }

                    NoticeGroupHeader {
                        id: header

                        width: parent.width
                        visible: row.isHeader
                        app: row.app
                        count: row.group.length
                        newest: row.group[0] ?? null
                        expanded: row.open
                        onToggled: root.toggle(row.app)
                        onDismissed: Notifs.removeGroup(row.app)
                    }

                    NoticeCard {
                        id: card

                        visible: !row.isHeader
                        x: row.multi ? Theme.spacing.md : 0
                        width: parent.width - x
                        notice: row.isHeader ? null : row.modelData
                        showActions: true
                        grouped: row.multi

                        Behavior on x {
                            Anim {}
                        }
                    }
                }
            }
        }
    }
}
