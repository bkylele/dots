pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.modules.dashboard

Item {
    id: root

    property real diameter: Config.dashboard.size
    property string displayedDetail: ""
    readonly property bool modal: Dashboard.detail !== ""
    readonly property bool compact: diameter < 480

    Connections {
        target: Dashboard
        function onDetailChanged(): void {
            if (Dashboard.detail !== "")
                root.displayedDetail = Dashboard.detail;
        }
    }

    Flickable {
        id: viewport

        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: Math.max(height, overview.implicitHeight)
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        opacity: root.modal ? 0.2 : 1
        Behavior on opacity { Anim { duration: Theme.anim.fast } }

        GridLayout {
            id: overview

            width: viewport.width
            y: Math.max(0, (viewport.height - implicitHeight) / 2)
            columns: 2
            columnSpacing: root.compact ? Theme.spacing.sm : Theme.spacing.xl
            rowSpacing: root.compact ? Theme.spacing.xs : Theme.spacing.md

            WeatherSummary {
                Layout.row: 0
                Layout.column: 0
                Layout.columnSpan: root.compact ? 1 : 2
                Layout.alignment: Qt.AlignHCenter | Qt.AlignBottom
                Layout.maximumWidth: root.compact ? clock.side : viewport.width
                Layout.preferredHeight: root.compact ? 29 : 51
                compact: root.compact
            }

            DotClock {
                id: clock
                Layout.row: 1
                Layout.column: 0
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                readonly property real side: Math.min(root.diameter * 0.26, viewport.width * 0.41)
                Layout.preferredWidth: side
                Layout.preferredHeight: side
            }

            ColumnLayout {
                id: controls

                readonly property int count: Config.dashboard.quickActions.length
                readonly property real availableWidth: viewport.width - clock.side - overview.columnSpacing
                readonly property int maxColumns: Math.max(1, Math.floor(
                    (availableWidth - Theme.spacing.md * 2 + actionGrid.spacing)
                    / (Theme.size.button + actionGrid.spacing)))

                Layout.row: root.compact ? 0 : 1
                Layout.column: 1
                Layout.rowSpan: root.compact ? 2 : 1
                Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                Layout.preferredWidth: count > 0 ? buttons.implicitWidth : Math.min(availableWidth, 180)
                spacing: root.compact ? Theme.spacing.xs : Theme.spacing.sm

                ResourceMonitor {
                    Layout.fillWidth: true
                    compact: root.compact
                }

                StyledRect {
                    id: buttons

                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                    visible: controls.count > 0
                    implicitWidth: actionGrid.implicitWidth + Theme.spacing.md * 2
                    implicitHeight: actionGrid.implicitHeight + (root.compact ? Theme.spacing.xs : Theme.spacing.sm) * 2
                    radius: Theme.radius.lg
                    color: Theme.color.card

                    Grid {
                        id: actionGrid

                        anchors.centerIn: parent
                        spacing: root.compact ? Theme.spacing.xs : Theme.spacing.sm
                        columns: Math.min(controls.maxColumns, Math.max(1, controls.count))

                        Repeater {
                            model: Config.dashboard.quickActions

                            EntryLoader {
                                required property var modelData

                                width: Theme.size.button
                                height: Theme.size.button
                                entry: modelData
                                folder: "modules/dashboard/quickactions"
                            }
                        }
                    }
                }
            }

            Calendar {
                Layout.row: 2
                Layout.column: 0
                Layout.columnSpan: 2
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Math.min(viewport.width * (root.compact ? 0.91 : 1), 390)
                Layout.preferredHeight: root.compact ? 107 : 146
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.modal
        onClicked: Dashboard.closeDetail()
    }

    StyledRect {
        anchors.centerIn: parent
        width: Math.min(parent.width, root.diameter * 0.68)
        height: parent.height
        radius: Theme.radius.xl
        color: Theme.color.surface
        border.width: 1
        border.color: Theme.color.outline
        opacity: root.modal ? 1 : 0
        scale: root.modal ? 1 : 0.94
        visible: opacity > 0
        enabled: root.modal
        Behavior on opacity { Anim { duration: Theme.anim.fast } }
        Behavior on scale { Anim { duration: Theme.anim.fast } }
        onOpacityChanged: {
            if (opacity === 0 && !root.modal)
                root.displayedDetail = "";
        }

        Loader {
            anchors.fill: parent
            anchors.margins: Theme.spacing.md
            source: root.displayedDetail ? Registry.url("modules/dashboard/details", root.displayedDetail) : ""
        }
    }
}
