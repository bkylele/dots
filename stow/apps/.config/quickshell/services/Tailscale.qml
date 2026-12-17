pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Tailscale state from the `tailscale` CLI (it has no native Quickshell
// module). Polls only while something is looking: every 30 s for the quick
// action (`refs`), every 3 s while the detail page is open (`detailRefs`).
Singleton {
    id: root

    property int refs: 0
    property int detailRefs: 0

    property string backendState: ""
    property var peers: []
    property string selfName: ""
    property string exitNodeId: ""
    property bool busy: false
    property string error: ""
    readonly property bool running: backendState === "Running"
    readonly property bool needsLogin: backendState === "NeedsLogin"

    readonly property bool active: refs + detailRefs > 0
    readonly property bool detailOpen: detailRefs > 0
    property string lastPeersJson: ""

    onActiveChanged: if (active) refresh()
    onDetailOpenChanged: if (detailOpen) refresh()

    function refresh(): void {
        if (!statusProc.running)
            statusProc.running = true;
    }

    function toggle(): void {
        if (!Exec.allowed("change Tailscale state"))
            return;
        if (busy)
            return;
        busy = true;
        error = "";
        actionProc.command = ["tailscale", running ? "down" : "up"];
        actionProc.running = true;
    }

    function stripSuffix(name: string, suffix: string): string {
        let result = name.replace(/\.$/, "");
        if (suffix && result.indexOf("." + suffix) > 0)
            result = result.substring(0, result.length - suffix.length - 1);
        return result;
    }

    function applyStatus(json: var): void {
        backendState = json.BackendState || "";
        exitNodeId = json.ExitNodeStatus?.ID || "";
        const suffix = json.MagicDNSSuffix || "";
        selfName = stripSuffix(json.Self?.DNSName || "", suffix);
        const raw = json.Peer || {};
        const list = Object.keys(raw).map(key => {
            const peer = raw[key];
            return {
                id: peer.ID || "",
                host: peer.HostName || stripSuffix(peer.DNSName || "", suffix),
                online: peer.Online === true,
                route: peer.CurAddr ? "direct" : peer.Relay ? "relay " + peer.Relay : "",
                isExitNode: exitNodeId !== "" && peer.ID === exitNodeId,
                offersExit: peer.ExitNodeOption === true
            };
        });
        list.sort((a, b) => a.online !== b.online ? (a.online ? -1 : 1) : a.host.localeCompare(b.host));
        // Skip identical lists so the peer rows aren't rebuilt on every poll.
        const encoded = JSON.stringify(list);
        if (encoded !== lastPeersJson) {
            lastPeersJson = encoded;
            peers = list;
        }
    }

    Process {
        id: statusProc

        command: ["tailscale", "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.applyStatus(JSON.parse(text)); }
                catch (e) { root.backendState = ""; root.peers = []; }
            }
        }
    }

    Process {
        id: actionProc

        stderr: StdioCollector {
            onStreamFinished: if (text.trim() !== "") root.error = text.trim()
        }
        onExited: {
            root.busy = false;
            root.refresh();
        }
    }

    Timer {
        interval: root.detailOpen ? 3000 : 30000
        running: root.active
        repeat: true
        onTriggered: root.refresh()
    }
}
