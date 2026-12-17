pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// The built-in display exposes its current value in sysfs; the active logind
// session authorizes writes. Coalesce key repeats and slider input while a write
// is in progress, using the latest requested level for relative adjustments.
Singleton {
    id: root

    property string device: ""
    property int pending: -1
    property int inFlight: -1

    readonly property int maximum: parseInt(maxFile.loaded ? maxFile.text().trim() : "0") || 0
    readonly property int current: parseInt(currentFile.loaded ? currentFile.text().trim() : "0") || 0
    readonly property int percent: maximum > 0 ? Math.round((pending >= 0 ? pending : current) * 100 / maximum) : 0
    readonly property bool available: device !== "" && maximum > 0 && currentFile.loaded

    signal changed

    function setPercent(value: real): string {
        if (!available)
            return "backlight unavailable";
        // A zero backlight level is valid on devices that support it and can
        // turn the built-in display's backlight fully off.
        const target = Math.round(Math.max(0, Math.min(100, value)) * maximum / 100);
        if (!Exec.allowed("change brightness")) {
            changed();
            return "brightness change skipped (dry run)";
        }
        pending = target;
        queue.restart();
        changed();
        return `brightness ${percent}%`;
    }

    function applyPending(): void {
        if (pending < 0 || writer.running || inFlight >= 0)
            return;
        inFlight = pending;
        writer.running = true;
    }

    Timer {
        id: queue

        interval: 45
        onTriggered: root.applyPending()
    }

    Process {
        id: detect

        running: true
        command: ["sh", "-c", "for d in /sys/class/backlight/*; do [ -r \"$d/brightness\" ] && basename \"$d\" && exit; done"]
        stdout: StdioCollector {
            onStreamFinished: root.device = text.trim()
        }
    }

    FileView {
        id: maxFile
        path: root.device === "" ? "" : `/sys/class/backlight/${root.device}/max_brightness`
        printErrors: false
    }

    FileView {
        id: currentFile
        path: root.device === "" ? "" : `/sys/class/backlight/${root.device}/brightness`
        blockLoading: true
        printErrors: false
    }

    Process {
        id: writer

        command: ["busctl", "--system", "--timeout=3s", "call", "org.freedesktop.login1",
            "/org/freedesktop/login1/session/auto", "org.freedesktop.login1.Session",
            "SetBrightness", "ssu", "backlight", root.device, String(root.inFlight)]

        stderr: StdioCollector { id: failure }

        onExited: code => {
            const completed = root.inFlight;
            root.inFlight = -1;
            currentFile.reload();
            if (root.pending === completed)
                root.pending = -1;
            if (code !== 0)
                console.warn("Brightness: logind rejected update:", failure.text.trim());
            if (root.pending >= 0)
                queue.restart();
        }
    }

    IpcHandler {
        target: "brightness"

        function up(): string { return root.setPercent(root.percent + Config.osd.brightnessStep); }
        function down(): string { return root.setPercent(root.percent - Config.osd.brightnessStep); }
        function set(percent: string): string {
            const value = Number(percent);
            return percent.trim() !== "" && Number.isFinite(value) ? root.setPercent(value) : "invalid brightness";
        }
    }
}
