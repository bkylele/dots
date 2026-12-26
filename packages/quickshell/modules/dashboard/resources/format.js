.pragma library

// Formatting helpers for the resource monitor.

const units = ["B", "KiB", "MiB", "GiB", "TiB"];

// 1536 -> "1.5 KiB"; unit chosen so the number stays below 1000.
function bytes(value) {
    if (!(value >= 0))
        return "—";
    let v = value;
    let i = 0;
    while (v >= 1000 && i < units.length - 1) {
        v /= 1024;
        i++;
    }
    return (i === 0 ? Math.round(v) : v < 10 ? v.toFixed(2) : v < 100 ? v.toFixed(1) : Math.round(v)) + " " + units[i];
}

// Always in GiB: "6.8".
function gib(value) {
    return (value / (1024 * 1024 * 1024)).toFixed(1);
}

// Bytes per second: "1.2 MB/s" (decimal-ish units, like network tools).
function rate(value) {
    if (!(value >= 0))
        return "—";
    const names = ["B/s", "KB/s", "MB/s", "GB/s"];
    let v = value;
    let i = 0;
    while (v >= 1000 && i < names.length - 1) {
        v /= 1000;
        i++;
    }
    return (i === 0 ? Math.round(v) : v < 10 ? v.toFixed(2) : v < 100 ? v.toFixed(1) : Math.round(v)) + " " + names[i];
}

// 93784 -> "1d 2h", 3700 -> "1h 1m", 90 -> "1m".
function duration(seconds) {
    if (!(seconds >= 0))
        return "—";
    const d = Math.floor(seconds / 86400);
    const h = Math.floor(seconds / 3600) % 24;
    const m = Math.floor(seconds / 60) % 60;
    if (d > 0)
        return d + "d " + h + "h";
    if (h > 0)
        return h + "h " + m + "m";
    return m + "m";
}
