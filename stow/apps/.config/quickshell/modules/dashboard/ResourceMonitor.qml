pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.config
import qs.theme

StyledRect {
    id: root

    property bool compact: false
    property int cpuPercent: -1
    property int memoryPercent: -1
    property real temperature: -1
    property string uptime: "—"
    property real lastCpuTotal: 0
    property real lastCpuIdle: 0

    implicitHeight: content.implicitHeight + Theme.spacing.xs * 2
    radius: Theme.radius.lg
    color: Theme.color.card

    FileView {
        id: cpuFile

        path: "/proc/stat"
        printErrors: false
        onLoaded: {
            const times = text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
            if (times.length < 5)
                return;
            const total = times.reduce((sum, time) => sum + time, 0);
            const idle = times[3] + times[4];
            const elapsed = total - root.lastCpuTotal;
            if (root.lastCpuTotal > 0 && elapsed > 0)
                root.cpuPercent = Math.round(100 * (1 - (idle - root.lastCpuIdle) / elapsed));
            root.lastCpuTotal = total;
            root.lastCpuIdle = idle;
        }
    }

    FileView {
        id: memoryFile

        path: "/proc/meminfo"
        printErrors: false
        onLoaded: {
            const contents = text();
            const total = Number(contents.match(/^MemTotal:\s+(\d+)/m)?.[1]);
            const available = Number(contents.match(/^MemAvailable:\s+(\d+)/m)?.[1]);
            if (total > 0 && Number.isFinite(available))
                root.memoryPercent = Math.round(100 * (total - available) / total);
        }
    }

    FileView {
        id: temperatureFile

        path: "/sys/class/thermal/thermal_zone0/temp"
        printErrors: false
        onLoaded: {
            const milliCelsius = Number(text().trim());
            if (milliCelsius > 0)
                root.temperature = milliCelsius / 1000;
        }
    }

    FileView {
        id: uptimeFile

        path: "/proc/uptime"
        printErrors: false
        onLoaded: {
            const seconds = Number(text().trim().split(/\s+/)[0]);
            if (seconds > 0)
                root.uptime = qsTr("%1h %2m").arg(Math.floor(seconds / 3600)).arg(Math.floor(seconds / 60) % 60);
        }
    }

    Timer {
        interval: Math.max(1, Config.dashboard.statsInterval) * 1000
        running: root.visible && root.enabled
        repeat: true
        onTriggered: {
            cpuFile.reload();
            memoryFile.reload();
            temperatureFile.reload();
            uptimeFile.reload();
        }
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
            value: root.cpuPercent < 0 ? "—" : root.cpuPercent + "%"
            fraction: root.cpuPercent / 100
        }

        Meter {
            Layout.fillWidth: true
            icon: "memory"
            label: qsTr("Memory")
            value: root.memoryPercent < 0 ? "—" : root.memoryPercent + "%"
            fraction: root.memoryPercent / 100
        }

        Meter {
            Layout.fillWidth: true
            icon: "thermometer"
            label: qsTr("Temperature")
            value: root.temperature < 0 ? "—" : Math.round(root.temperature) + "°C"
            fraction: root.temperature / 100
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
