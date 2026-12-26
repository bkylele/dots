pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// CPU, memory, temperature and uptime, read from /proc and /sys. Views don't
// poll: they hold a reference (`Ref { service: SystemStats }`), and sampling
// runs only while refs > 0. The last values are kept in between, so a
// reopened dashboard shows data immediately.
//
// The detailed resource monitor also holds `Ref { service: SystemStats;
// counter: "detailRefs" }`: while detailRefs > 0 the service also samples
// network throughput (/proc/net/dev), mounted filesystems (df, every few
// ticks) and the busiest processes (top), and every sampled metric keeps a
// short history for sparklines. Sampling needs refs > 0 as well, so hold both.
Singleton {
    id: root

    // Views that are showing the stats: refs++ / refs-- (use Ref).
    property int refs: 0
    // Views that also want the detailed sampling (see above).
    property int detailRefs: 0

    // Percent; -1 until known (CPU needs two samples).
    property int cpuPercent: -1
    property int memoryPercent: -1
    // °C; -1 when unknown.
    property real temperature: -1
    property real uptimeSeconds: -1

    // Samples kept per history (oldest first), `intervalMs` apart.
    readonly property int historyLength: 60
    // Newest last; they start empty and grow to historyLength, so graphs
    // only draw what was actually measured.
    property var cpuHistory: []
    property var memoryHistory: []
    property var netDownHistory: []
    property var netUpHistory: []

    // Per-core load, percent (empty until known).
    property var cpuCores: []

    // Bytes.
    property real memoryUsedBytes: 0
    property real memoryTotalBytes: 0
    property real swapUsedBytes: 0
    property real swapTotalBytes: 0

    // Network throughput over all non-loopback, non-virtual interfaces, bytes
    // per second; -1 until two samples exist. (detailRefs)
    property real netDown: -1
    property real netUp: -1

    // Mounted filesystems: [{ mount, device, fstype, size, used }], bytes. (detailRefs)
    property var disks: []
    // Busiest processes by CPU: [{ pid, name, cpu, memory }], cpu in percent
    // of one core, memory in bytes. Up to 6. (detailRefs)
    property var processes: []

    readonly property int intervalMs: Math.max(1, Config.dashboard.statsInterval) * 1000

    property real lastCpuTotal: 0
    property real lastCpuIdle: 0
    property real lastCpuSample: 0   // Date.now() of the last /proc/stat read
    property var lastCores: []
    property real lastNetDown: 0
    property real lastNetUp: 0
    property real lastNetSample: 0
    property int tick: 0

    function refresh(): void {
        cpuFile.reload();
        memoryFile.reload();
        temperatureFile.reload();
        uptimeFile.reload();
        if (detailRefs > 0)
            refreshDetail();
        tick++;
    }

    function refreshDetail(): void {
        netFile.reload();
        if (tick % 5 === 0 && !diskProcess.running)
            diskProcess.running = true;
        if (!topProcess.running)
            topProcess.running = true;
    }

    // A history with `value` appended, keeping the newest historyLength samples.
    function pushed(history: var, value: real): var {
        const next = history.slice(-(historyLength - 1));
        next.push(Math.max(0, value));
        return next;
    }

    // A readable process name: Nix wraps programs as ".foo-wrapped", and top
    // cuts names at 15 characters (".quickshell-wra").
    function processName(name: string): string {
        if (!name.startsWith(".") || name.length < 2)
            return name;
        const bare = name.slice(1).replace(/-wrapped$/, "");
        return name.length >= 15 ? bare.replace(/-w(r(a(p(p(e(d)?)?)?)?)?)?$/, "") : bare;
    }

    // Reloads at once when the first view appears, instead of waiting a full
    // interval. The CPU percentage is a delta between two samples; if the
    // previous one is old it would average over the whole closed period, so
    // start a fresh baseline and take the second sample shortly after.
    onRefsChanged: {
        if (refs !== 1)
            return;
        const stale = Date.now() - lastCpuSample > 2 * intervalMs;
        if (stale) {
            lastCpuTotal = 0;
            lastCores = [];
        }
        if (temperatureFile.path === "")
            temperatureProbe.running = true;
        tick = 0;
        refresh();
        if (stale)
            cpuFollowUp.restart();
    }

    onDetailRefsChanged: {
        if (detailRefs === 1 && refs > 0) {
            tick = 0;
            refreshDetail();
        }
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
            const lines = text().split("\n");
            const times = lines[0].trim().split(/\s+/).slice(1, 9).map(Number);
            if (times.length < 5)
                return;
            const total = times.reduce((sum, time) => sum + time, 0);
            const idle = times[3] + times[4];
            const elapsed = total - root.lastCpuTotal;
            const now = Date.now();
            if (root.lastCpuTotal > 0 && elapsed > 0) {
                root.cpuPercent = Math.round(100 * (1 - (idle - root.lastCpuIdle) / elapsed));
                // The quick follow-up after a stale start isn't a history tick.
                if (now - root.lastCpuSample > root.intervalMs / 2)
                    root.cpuHistory = root.pushed(root.cpuHistory, root.cpuPercent);
            }
            root.lastCpuTotal = total;
            root.lastCpuIdle = idle;
            root.lastCpuSample = now;

            // Per core, against the previous sample's [total, idle] by index.
            const previous = root.lastCores;
            const current = [];
            const cores = [];
            for (let i = 1; i < lines.length && /^cpu\d/.test(lines[i]); i++) {
                const t = lines[i].trim().split(/\s+/).slice(1, 9).map(Number);
                const sum = t.reduce((a, b) => a + b, 0);
                const idl = t[3] + t[4];
                const before = previous[i - 1];
                const span = before ? sum - before[0] : 0;
                cores.push(span > 0 ? Math.round(100 * (1 - (idl - before[1]) / span)) : 0);
                current.push([sum, idl]);
            }
            root.lastCores = current;
            if (previous.length > 0 && cores.length > 0)
                root.cpuCores = cores;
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
            if (total > 0 && Number.isFinite(available)) {
                root.memoryPercent = Math.round(100 * (total - available) / total);
                root.memoryTotalBytes = total * 1024;
                root.memoryUsedBytes = (total - available) * 1024;
                root.memoryHistory = root.pushed(root.memoryHistory, root.memoryPercent);
            }
            const swapTotal = Number(contents.match(/^SwapTotal:\s+(\d+)/m)?.[1]);
            const swapFree = Number(contents.match(/^SwapFree:\s+(\d+)/m)?.[1]);
            if (Number.isFinite(swapTotal) && Number.isFinite(swapFree)) {
                root.swapTotalBytes = swapTotal * 1024;
                root.swapUsedBytes = (swapTotal - swapFree) * 1024;
            }
        }
    }

    FileView {
        id: temperatureFile

        // Set by temperatureProbe: the CPU's hwmon sensor, else thermal_zone0.
        path: ""
        printErrors: false
        onLoaded: {
            const milliCelsius = Number(text().trim());
            if (milliCelsius > 0)
                root.temperature = milliCelsius / 1000;
        }
    }

    Process {
        id: temperatureProbe

        command: ["sh", "-c", "for d in /sys/class/hwmon/hwmon*; do case \"$(cat \"$d/name\" 2>/dev/null)\" in coretemp|k10temp|zenpower|cpu_thermal|cpu-thermal) [ -r \"$d/temp1_input\" ] && echo \"$d/temp1_input\" && exit;; esac; done; echo /sys/class/thermal/thermal_zone0/temp"]
        stdout: StdioCollector {
            onStreamFinished: {
                temperatureFile.path = text.trim() || "/sys/class/thermal/thermal_zone0/temp";
                temperatureFile.reload();
            }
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

    FileView {
        id: netFile

        path: "/proc/net/dev"
        printErrors: false
        onLoaded: {
            let down = 0;
            let up = 0;
            for (const line of text().split("\n").slice(2)) {
                const colon = line.indexOf(":");
                if (colon < 0)
                    continue;
                const name = line.slice(0, colon).trim();
                if (name === "lo" || /^(veth|docker|br-|virbr|vnet)/.test(name))
                    continue;
                const fields = line.slice(colon + 1).trim().split(/\s+/);
                down += Number(fields[0]);
                up += Number(fields[8]);
            }
            const now = Date.now();
            const seconds = (now - root.lastNetSample) / 1000;
            // A baseline older than two intervals would average over a gap.
            if (root.lastNetSample > 0 && seconds > 0 && seconds < 2 * root.intervalMs / 1000 + 1 && down >= root.lastNetDown && up >= root.lastNetUp) {
                root.netDown = (down - root.lastNetDown) / seconds;
                root.netUp = (up - root.lastNetUp) / seconds;
                root.netDownHistory = root.pushed(root.netDownHistory, root.netDown);
                root.netUpHistory = root.pushed(root.netUpHistory, root.netUp);
            }
            root.lastNetDown = down;
            root.lastNetUp = up;
            root.lastNetSample = now;
        }
    }

    Process {
        id: diskProcess

        command: ["df", "-B1", "-x", "tmpfs", "-x", "devtmpfs", "-x", "overlay", "-x", "squashfs", "-x", "efivarfs", "-x", "ramfs", "-x", "fuse.portal", "-x", "fuse.gvfsd-fuse", "--output=size,used,fstype,source,target"]
        stdout: StdioCollector {
            onStreamFinished: {
                const bySource = {};
                for (const line of text.split("\n").slice(1)) {
                    const m = line.trim().match(/^(\d+)\s+(\d+)\s+(\S+)\s+(\S+)\s+(.+)$/);
                    if (!m || !m[4].startsWith("/dev/") || Number(m[1]) <= 0)
                        continue;
                    const entry = {
                        size: Number(m[1]),
                        used: Number(m[2]),
                        fstype: m[3],
                        device: m[4],
                        mount: m[5]
                    };
                    // Bind mounts and btrfs subvolumes repeat a device: keep the shortest mount.
                    const known = bySource[entry.device];
                    if (!known || entry.mount.length < known.mount.length)
                        bySource[entry.device] = entry;
                }
                const list = Object.values(bySource).sort((a, b) => a.mount.length - b.mount.length).slice(0, 4);
                if (JSON.stringify(list) !== JSON.stringify(root.disks))
                    root.disks = list;
            }
        }
    }

    // Per-process CPU needs two frames of top: ps (and top's first frame)
    // report an average over the process's whole life.
    Process {
        id: topProcess

        command: ["top", "-b", "-n", "2", "-d", "0.5", "-w", "512", "-o", "%CPU"]
        environment: ({
                LC_ALL: "C"
            })
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                let header = -1;
                for (let i = lines.length - 1; i >= 0; i--) {
                    if (/^\s*PID\s/.test(lines[i])) {
                        header = i;
                        break;
                    }
                }
                if (header < 0)
                    return;
                const unit = {
                    k: 1024,
                    m: 1024 * 1024,
                    g: 1024 * 1024 * 1024,
                    t: 1024 * 1024 * 1024 * 1024
                };
                const list = [];
                for (const line of lines.slice(header + 1)) {
                    const f = line.trim().split(/\s+/);
                    if (f.length < 12)
                        continue;
                    const name = root.processName(f.slice(11).join(" "));
                    if (name === "top")
                        continue;
                    // RES is in KiB unless it carries a suffix (m, g, t).
                    const res = f[5].match(/^([\d.]+)([kmgt])?$/);
                    list.push({
                        pid: Number(f[0]),
                        name: name,
                        cpu: Number(f[8]),
                        memory: res ? Number(res[1]) * (res[2] ? unit[res[2]] : 1024) : 0
                    });
                    if (list.length >= 6)
                        break;
                }
                root.processes = list;
            }
        }
    }
}
