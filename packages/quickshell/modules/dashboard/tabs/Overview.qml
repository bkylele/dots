pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.modules.dashboard

// First tab: the dot clock beside the weather and the quick actions, and the
// calendar below. The detailed resource monitor has its own tab.
DashboardTab {
    id: root
    title: qsTr("overview")

    Flickable {
        id: viewport

        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: Math.max(height, overview.implicitHeight)
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds

        GridLayout {
            id: overview

            width: viewport.width
            y: Math.max(0, (viewport.height - implicitHeight) / 2)
            columns: 2
            columnSpacing: root.compact ? Theme.spacing.sm : Theme.spacing.xl
            rowSpacing: root.compact ? Theme.spacing.sm : Theme.spacing.lg

            DotClock {
                id: clock

                readonly property real side: Math.min(root.diameter * 0.26, viewport.width * 0.41)

                Layout.row: 0
                Layout.column: 0
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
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
                // Rows needed at the widest layout, then the fewest columns
                // that still fit them: 6 actions become 3x2, not 5+1.
                readonly property int rows: Math.max(1, Math.ceil(count / maxColumns))
                readonly property int columns: Math.max(1, Math.ceil(count / rows))

                Layout.row: 0
                Layout.column: 1
                Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
                Layout.preferredWidth: count > 0 ? buttons.implicitWidth : Math.min(availableWidth, 180)
                spacing: root.compact ? Theme.spacing.xs : Theme.spacing.sm

                Card {
                    Layout.fillWidth: true
                    implicitHeight: weather.implicitHeight + (root.compact ? Theme.spacing.xs : Theme.spacing.sm) * 2

                    WeatherSummary {
                        id: weather

                        anchors.fill: parent
                        anchors.margins: root.compact ? Theme.spacing.xs : Theme.spacing.sm
                        implicitHeight: root.compact ? 32 : 58
                        compact: root.compact
                    }
                }

                Card {
                    id: buttons

                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                    visible: controls.count > 0
                    implicitWidth: Math.min(controls.count, controls.maxColumns) * (Theme.size.button + actionGrid.spacing)
                        - actionGrid.spacing + Theme.spacing.md * 2
                    implicitHeight: actionGrid.implicitHeight + (root.compact ? Theme.spacing.xs : Theme.spacing.sm) * 2

                    Grid {
                        id: actionGrid

                        anchors.centerIn: parent
                        spacing: root.compact ? Theme.spacing.xs : Theme.spacing.sm
                        columns: controls.columns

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
                Layout.row: 1
                Layout.column: 0
                Layout.columnSpan: 2
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: Math.min(viewport.width * (root.compact ? 0.91 : 1), 390)
                Layout.preferredHeight: root.compact ? 120 : 190
            }
        }
    }
}
