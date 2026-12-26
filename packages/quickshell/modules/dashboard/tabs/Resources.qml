pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.config
import qs.theme
import qs.components
import qs.services
import qs.modules.dashboard
import qs.modules.dashboard.resources
import "../resources/format.js" as Format

// Third tab: a resource monitor. CPU, memory, network, the busiest processes,
// disks, and uptime with the battery's health. All sampling is in SystemStats
// and Battery; this view only holds references while it is visible.
DashboardTab {
    id: root
    title: qsTr("resources")

    readonly property real gap: root.compact ? Theme.spacing.xs : Theme.spacing.sm
    readonly property int processRows: 5
    readonly property int diskSlots: 4
    readonly property bool hasBattery: Battery.available && Battery.chargeKnown

    Ref {
        service: SystemStats
        active: root.visible
    }

    Ref {
        service: SystemStats
        counter: "detailRefs"
        active: root.visible
    }

    Ref {
        service: Battery
        active: root.visible
    }

    Flickable {
        id: viewport

        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: Math.max(height, grid.implicitHeight)
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds

        GridLayout {
            id: grid

            width: viewport.width
            y: Math.max(0, (viewport.height - implicitHeight) / 2)
            columns: 2
            columnSpacing: root.gap
            rowSpacing: root.gap
            uniformCellWidths: true

            // CPU
            ResourceCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                icon: "cpu_64_bit"
                title: qsTr("CPU")
                detail: SystemStats.temperature < 0 ? "" : Math.round(SystemStats.temperature) + "°C"
                headline: SystemStats.cpuPercent < 0 ? "—" : SystemStats.cpuPercent + "%"

                Sparkline {
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.compact ? 32 : 54
                    values: SystemStats.cpuHistory
                    maxValue: 100
                    interval: SystemStats.intervalMs
                    capacity: SystemStats.historyLength
                    color: Theme.color.primary
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 20
                    spacing: 2
                    visible: SystemStats.cpuCores.length > 0

                    Repeater {
                        model: SystemStats.cpuCores.length

                        StyledRect {
                            id: core

                            required property int index
                            readonly property real level: Math.max(0, Math.min(1, (SystemStats.cpuCores[index] ?? 0) / 100))

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Math.min(width, Theme.radius.xs) / 2
                            color: Theme.color.outline

                            StyledRect {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: Math.max(parent.radius * 2, parent.height * core.level)
                                radius: parent.radius
                                color: core.level >= 0.9 ? Theme.color.danger : core.level >= 0.75 ? Theme.color.warning : Theme.color.primary

                                Behavior on height {
                                    Anim {
                                        duration: Theme.anim.slow
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Memory
            ResourceCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                icon: "memory"
                title: qsTr("Memory")
                headline: SystemStats.memoryPercent < 0 ? "—" : SystemStats.memoryPercent + "%"

                Sparkline {
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.compact ? 32 : 54
                    values: SystemStats.memoryHistory
                    maxValue: 100
                    interval: SystemStats.intervalMs
                    capacity: SystemStats.historyLength
                    color: Theme.color.success
                }

                RowLayout {
                    Layout.fillWidth: true

                    StyledText {
                        Layout.fillWidth: true
                        text: qsTr("Used")
                        font.pixelSize: Theme.font.sm
                        color: Theme.color.textMuted
                    }

                    NumberText {
                        sample: "00.0 / 00.0 GiB"
                        text: qsTr("%1 / %2 GiB").arg(Format.gib(SystemStats.memoryUsedBytes)).arg(Format.gib(SystemStats.memoryTotalBytes))
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: SystemStats.swapTotalBytes > 0
                    spacing: Theme.spacing.sm

                    StyledText {
                        text: qsTr("Swap")
                        font.pixelSize: Theme.font.sm
                        color: Theme.color.textMuted
                    }

                    LevelBar {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        value: SystemStats.swapTotalBytes > 0 ? SystemStats.swapUsedBytes / SystemStats.swapTotalBytes : 0
                    }

                    NumberText {
                        sample: "00.0 GiB"
                        text: qsTr("%1 GiB").arg(Format.gib(SystemStats.swapUsedBytes))
                    }
                }
            }

            // Network
            ResourceCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                icon: "lan"
                title: qsTr("Network")

                NetRow {
                    icon: "arrow_down"
                    rate: SystemStats.netDown
                    history: SystemStats.netDownHistory
                    tone: Theme.color.primary
                }

                NetRow {
                    icon: "arrow_up"
                    rate: SystemStats.netUp
                    history: SystemStats.netUpHistory
                    tone: Theme.color.success
                }
            }

            // Processes
            ResourceCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                icon: "format_list_numbered"
                title: qsTr("Processes")
                headline: qsTr("CPU")
                headlineSample: "000%"
                spacing: 0

                Repeater {
                    model: root.processRows

                    RowLayout {
                        id: row

                        required property int index
                        readonly property var proc: SystemStats.processes[index] ?? null

                        Layout.fillWidth: true
                        Layout.preferredHeight: procMetrics.height + 2
                        spacing: Theme.spacing.xs

                        StyledText {
                            Layout.fillWidth: true
                            text: row.proc?.name ?? ""
                            elide: Text.ElideRight
                            font.pixelSize: Theme.font.sm
                        }

                        NumberText {
                            sample: "1000 MiB"
                            text: row.proc ? Format.bytes(row.proc.memory) : ""
                            color: Theme.color.textMuted
                        }

                        NumberText {
                            sample: "000%"
                            text: row.proc ? Math.round(row.proc.cpu) + "%" : ""
                            font.weight: Font.DemiBold
                        }
                    }
                }

                TextMetrics {
                    id: procMetrics

                    text: "Ag"
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.sm
                }
            }

            // Disks
            ResourceCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                icon: "harddisk"
                title: qsTr("Disks")

                Repeater {
                    model: root.diskSlots

                    ColumnLayout {
                        id: disk

                        required property int index
                        readonly property var info: SystemStats.disks[index] ?? null

                        Layout.fillWidth: true
                        visible: info !== null
                        spacing: 2

                        RowLayout {
                            Layout.fillWidth: true

                            StyledText {
                                Layout.fillWidth: true
                                text: disk.info?.mount ?? ""
                                elide: Text.ElideMiddle
                                font.pixelSize: Theme.font.sm
                            }

                            StyledText {
                                text: disk.info ? qsTr("%1 / %2").arg(Format.bytes(disk.info.used)).arg(Format.bytes(disk.info.size)) : ""
                                font.pixelSize: Theme.font.sm
                                color: Theme.color.textMuted
                            }
                        }

                        LevelBar {
                            Layout.fillWidth: true
                            value: disk.info ? disk.info.used / disk.info.size : 0
                        }
                    }
                }
            }

            // Uptime and battery
            ResourceCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
                icon: root.hasBattery ? Battery.icon : "timer_outline"
                title: root.hasBattery ? qsTr("Battery") : qsTr("System")
                detail: root.hasBattery ? Battery.status : ""
                headline: root.hasBattery ? Battery.percent + "%" : ""
                accent: root.hasBattery && Battery.percent <= 15 && !Battery.pluggedIn ? Theme.color.danger : Theme.color.primary

                LevelBar {
                    Layout.fillWidth: true
                    visible: root.hasBattery
                    // Low is the bad end for a battery.
                    value: Battery.percent / 100
                    fill: Battery.charging ? Theme.color.success : Battery.percent <= 15 ? Theme.color.danger : Battery.percent <= 30 ? Theme.color.warning : Theme.color.primary
                }

                StatLine {
                    visible: root.hasBattery && Battery.healthPercent >= 0
                    label: qsTr("Health")
                    value: Battery.healthPercent + "%"
                }

                StatLine {
                    visible: root.hasBattery && Battery.cycleCount >= 0
                    label: qsTr("Cycles")
                    value: String(Battery.cycleCount)
                }

                StatLine {
                    label: qsTr("Uptime")
                    value: Format.duration(SystemStats.uptimeSeconds)
                }
            }
        }
    }

    // One direction of network traffic: icon, rate, history.
    component NetRow: RowLayout {
        id: net

        property string icon
        property real rate: -1
        property var history: []
        property color tone

        Layout.fillWidth: true
        spacing: Theme.spacing.xs

        Icon {
            name: net.icon
            size: Theme.font.md
            color: net.tone
        }

        NumberText {
            sample: "000.0 MB/s"
            text: Format.rate(net.rate)
            font.weight: Font.DemiBold
        }

        Sparkline {
            Layout.fillWidth: true
            Layout.preferredHeight: root.compact ? 24 : 34
            values: net.history
            minMax: 100 * 1000
            interval: SystemStats.intervalMs
            capacity: SystemStats.historyLength
            color: net.tone
        }
    }

    component StatLine: RowLayout {
        property string label
        property string value

        Layout.fillWidth: true

        StyledText {
            Layout.fillWidth: true
            text: parent.label
            font.pixelSize: Theme.font.sm
            color: Theme.color.textMuted
        }

        NumberText {
            sample: "00d 00h"
            text: parent.value
            font.weight: Font.DemiBold
        }
    }
}
