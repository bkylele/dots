pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// CPU, memory, temperature and uptime, read from /proc and /sys. Views don't
// poll: they hold a reference (`Ref { service: SystemStats }`), and sampling
// runs only while refs > 0. The last values are kept in between, so a
// reopened dashboard shows data immediately.
Singleton {
    id: root

    // Views that are showing the stats: refs++ / refs-- (use Ref).
    property int refs: 0

    // Percent; -1 until known (CPU needs two samples).
    property int cpuPercent: -1
    property int memoryPercent: -1
    // °C; -1 when unknown.
    property real temperature: -1
    property real uptimeSeconds: -1

    readonly property int intervalMs: Math.max(1, Config.dashboard.statsInterval) * 1000

    property real lastCpuTotal: 0
    property real lastCpuIdle: 0
    property real lastCpuSample: 0   // Date.now() of the last /proc/stat read

    function refresh(): void {
        cpuFile.reload();
        memoryFile.reload();
        temperatureFile.reload();
        uptimeFile.reload();
    }

    // Reloads at once when the first view appears, instead of waiting a full
    // interval. The CPU percentage is a delta between two samples; if the
    // previous one is old it would average over the whole closed period, so
    // start a fresh baseline and take the second sample shortly after.
    onRefsChanged: {
        if (refs !== 1)
            return;
        const stale = Date.now() - lastCpuSample > 2 * intervalMs;
        if (stale)
            lastCpuTotal = 0;
        refresh();
        if (stale)
            cpuFollowUp.restart();
    }

    Timer {
        interval: root.intervalMs
        running: root.refs > 0
        repeat: true
        onTriggered: root.refresh()
    }

    Timer {
        id: cpuFollowUp

        interval: 500
        onTriggered: cpuFile.reload()
    }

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
            root.lastCpuSample = Date.now();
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
                root.uptimeSeconds = seconds;
        }
    }
}
