pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The laptop battery, read from /sys/class/power_supply. (UPower would push
// changes, but it isn't running on this system; enable services.upower in
// NixOS and this could switch to Quickshell.Services.UPower.)
//
// Sysfs doesn't notify, so this re-reads the files: every 30s normally, every 5s while
// something holds a reference (refs > 0), e.g. a visible battery widget.
Singleton {
    id: root

    // Device name under /sys/class/power_supply; auto-detected (first "BAT*").
    property string device: ""
    readonly property bool available: device !== ""

    property int percent: 0
    property bool chargeKnown: false
    // "Charging" | "Discharging" | "Full" | "Not charging" | "Unknown"
    property string status: "Unknown"
    readonly property bool charging: status === "Charging"
    readonly property bool pluggedIn: status === "Charging" || status === "Full" || status === "Not charging"

    // Battery health: full capacity as a percent of the design capacity, and
    // the charge cycle count; -1 when the battery doesn't report them.
    property int healthPercent: -1
    property int cycleCount: -1

    // Minutes until empty (discharging) or full (charging); -1 when unknown.
    property int minutesLeft: -1

    // Widgets that want fresher readings while visible: refs++ / refs--.
    property int refs: 0

    // Icon name for the current level, e.g. "battery_charging_60".
    readonly property string icon: {
        if (!available)
            return "battery_unknown";
        const level = Math.max(0, Math.min(100, Math.round(percent / 10) * 10));
        if (charging)
            return level >= 100 ? "battery_charging_100" : level <= 0 ? "battery_charging_outline" : `battery_charging_${level}`;
        if (level >= 100)
            return "battery";
        if (level <= 0)
            return "battery_outline";
        return `battery_${level}`;
    }

    function refresh(): void {
        if (!available) {
            detect.running = true;
            return;
        }
        for (const v of values)
            v.reload();
    }

    Component.onCompleted: refresh()

    Timer {
        interval: root.refs > 0 ? 5000 : 30000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: detect

        command: ["sh", "-c", "for d in /sys/class/power_supply/*; do [ \"$(cat \"$d/type\" 2>/dev/null)\" = Battery ] && basename \"$d\" && exit; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.device = text.trim();
            }
        }
    }

    // Sysfs files, re-read on every tick. Batteries report either energy_*
    // (µWh/µW) or charge_* (µAh/µA); whichever is missing just stays empty.
    component SysValue: FileView {
        required property string file
        readonly property string value: loaded ? text().trim() : ""

        path: root.device !== "" ? `/sys/class/power_supply/${root.device}/${file}` : ""
        printErrors: false
        onLoaded: root.recompute()
    }

    readonly property list<SysValue> values: [
        SysValue { id: capacity; file: "capacity" },
        SysValue { id: statusFile; file: "status" },
        SysValue { id: energyNow; file: "energy_now" },
        SysValue { id: energyFull; file: "energy_full" },
        SysValue { id: powerNow; file: "power_now" },
        SysValue { id: chargeNow; file: "charge_now" },
        SysValue { id: chargeFull; file: "charge_full" },
        SysValue { id: currentNow; file: "current_now" },
        SysValue { id: energyFullDesign; file: "energy_full_design" },
        SysValue { id: chargeFullDesign; file: "charge_full_design" },
        SysValue { id: cycles; file: "cycle_count" }
    ]

    function recompute(): void {
        const level = parseInt(capacity.value);
        chargeKnown = Number.isFinite(level);
        if (chargeKnown)
            percent = Math.max(0, Math.min(100, level));
        status = statusFile.value || "Unknown";

        const fullNow = parseFloat(energyFull.value !== "" ? energyFull.value : chargeFull.value);
        const design = parseFloat(energyFullDesign.value !== "" ? energyFullDesign.value : chargeFullDesign.value);
        healthPercent = fullNow > 0 && design > 0 ? Math.min(100, Math.round(100 * fullNow / design)) : -1;
        const cycleValue = parseInt(cycles.value);
        cycleCount = Number.isFinite(cycleValue) && cycleValue >= 0 ? cycleValue : -1;

        const energy = energyNow.value !== "" && powerNow.value !== "";
        const now = parseFloat(energy ? energyNow.value : chargeNow.value);
        const full = parseFloat(energy ? energyFull.value : chargeFull.value);
        const rate = Math.abs(parseFloat(energy ? powerNow.value : currentNow.value));
        if (rate > 0 && Number.isFinite(now) && status === "Discharging")
            minutesLeft = Math.round(now / rate * 60);
        else if (rate > 0 && Number.isFinite(now) && Number.isFinite(full) && status === "Charging")
            minutesLeft = Math.max(0, Math.round((full - now) / rate * 60));
        else
            minutesLeft = -1;
    }
}
