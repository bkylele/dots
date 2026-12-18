pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.theme

StyledRect {
    id: root

    property bool compact: false
    readonly property real uptimeSeconds: SystemStats.uptimeSeconds
    readonly property string uptime: uptimeSeconds < 0 ? "—" : qsTr("%1h %2m").arg(Math.floor(uptimeSeconds / 3600)).arg(Math.floor(uptimeSeconds / 60) % 60)

    implicitHeight: content.implicitHeight + Theme.spacing.xs * 2
    radius: Theme.radius.lg
    color: Theme.color.card

    // The service samples only while a view like this one is showing.
    Ref {
        service: SystemStats
        active: root.visible
    }

    ColumnLayout {
        id: content

        anchors.fill: parent
        anchors.margins: Theme.spacing.xs
        anchors.leftMargin: Theme.spacing.sm
        anchors.rightMargin: Theme.spacing.sm
        spacing: root.compact ? 1 : Theme.spacing.xs

        Meter {
            Layout.fillWidth: true
            icon: "cpu_64_bit"
            label: qsTr("CPU")
            value: SystemStats.cpuPercent < 0 ? "—" : SystemStats.cpuPercent + "%"
            fraction: SystemStats.cpuPercent / 100
        }

        Meter {
            Layout.fillWidth: true
            icon: "memory"
            label: qsTr("Memory")
            value: SystemStats.memoryPercent < 0 ? "—" : SystemStats.memoryPercent + "%"
            fraction: SystemStats.memoryPercent / 100
        }

        Meter {
            Layout.fillWidth: true
            icon: "thermometer"
            label: qsTr("Temperature")
            value: SystemStats.temperature < 0 ? "—" : Math.round(SystemStats.temperature) + "°C"
            fraction: SystemStats.temperature / 100
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: qsTr("Uptime %1").arg(root.uptime)
            font.pixelSize: Theme.font.xs
            color: Theme.color.textMuted
        }
    }

    TextMetrics {
        id: valueMetrics

        text: "100°C"
        font.family: Theme.font.family
        font.pixelSize: Theme.font.sm
        font.weight: Font.DemiBold
    }

    component Meter: RowLayout {
        id: meter

        required property string icon
        required property string label
        required property string value
        required property real fraction

        spacing: root.compact ? Theme.spacing.xs : Theme.spacing.sm
        Accessible.role: Accessible.StaticText
        Accessible.name: qsTr("%1 %2").arg(label).arg(value)

        Icon {
            Layout.preferredWidth: Theme.size.icon
            Layout.preferredHeight: root.compact ? Theme.font.md : implicitHeight
            name: meter.icon
            size: Theme.font.md
            color: Theme.color.textMuted
            Accessible.ignored: true
        }

        StyledRect {
            Layout.fillWidth: true
            Layout.preferredHeight: root.compact ? 4 : 5
            radius: height / 2
            color: Theme.color.cardHigh

            StyledRect {
                anchors.left: parent.left
                width: parent.width * Math.max(0, Math.min(1, meter.fraction))
                height: parent.height
                radius: Math.min(width, height) / 2
                color: Theme.color.primary
                Behavior on width { Anim {} }
            }
        }

        StyledText {
            Layout.preferredWidth: Math.ceil(valueMetrics.advanceWidth)
            Layout.preferredHeight: root.compact ? Theme.font.md : implicitHeight
            horizontalAlignment: Text.AlignRight
            text: meter.value
            font: valueMetrics.font
            Accessible.ignored: true
        }
    }
}
