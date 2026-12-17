pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.UPower
import qs.services

// State and system actions owned by the dashboard. The singleton is the only
// writer for Wi-Fi scanning and connection state even when several screens
// instantiate the dashboard.
Singleton {
    id: root

    property string detail: ""
    readonly property bool wifiDetailOpen: detail === "wifi"
    property var wifiDevice: null
    property var orderedNetworks: []
    property string wifiPhase: "idle" // idle | connecting | needsPsk | error
    property var activeNetwork: null
    property string pskText: ""
    property bool pskAttempted: false
    property string wifiError: ""

    property string backendState: ""
    property var peers: []
    property string selfName: ""
    property string exitNodeId: ""
    property bool vpnBusy: false
    property bool vpnDetailOpen: false
    property string vpnError: ""
    property string lastPeersJson: ""
    readonly property bool vpnRunning: backendState === "Running"
    readonly property bool vpnNeedsLogin: backendState === "NeedsLogin"
    readonly property bool powerProfileOn: PowerProfiles.profile !== PowerProfile.Balanced
    readonly property bool powerProfilePerformanceAvailable: PowerProfiles.hasPerformanceProfile

    function setDetail(id: string): void {
        if (detail === id)
            return;
        detail = id;
        if (id !== "wifi")
            resetWifi();
        vpnDetailOpen = id === "vpn";
        if (id === "vpn")
            refreshVpn();
    }

    function closeDetail(): void {
        setDetail("");
    }

    function findWifiDevice(): void {
        const devices = Networking.devices.values;
        for (let i = 0; i < devices.length; i++) {
            if (devices[i].type === DeviceType.Wifi) {
                wifiDevice = devices[i];
                return;
            }
        }
        wifiDevice = null;
    }

    Component.onCompleted: {
        findWifiDevice();
        refreshVpn();
    }

    Connections {
        target: Networking.devices
        function onValuesChanged(): void { root.findWifiDevice(); }
    }

    Binding {
        target: root.wifiDevice
        property: "scannerEnabled"
        value: true
        when: root.wifiDevice !== null && root.wifiDetailOpen && !Exec.dryRun
    }

    function signalBucket(strength: real): int {
        return Math.max(1, Math.min(4, Math.ceil(strength * 4)));
    }

    function isSecured(security: var): bool {
        return security !== WifiSecurityType.Open && security !== WifiSecurityType.Owe;
    }

    function canUsePsk(security: var): bool {
        return security === WifiSecurityType.WpaPsk
            || security === WifiSecurityType.Wpa2Psk
            || security === WifiSecurityType.Sae;
    }

    function recomputeNetworks(): void {
        if (wifiPhase !== "idle")
            return; // keep a password row stable while connecting
        if (!wifiDevice) {
            orderedNetworks = [];
            return;
        }

        const networks = wifiDevice.networks.values;
        const seen = ({});
        const list = [];
        for (let i = 0; i < networks.length; i++) {
            const network = networks[i];
            if (!network.name || seen[network.name])
                continue;
            seen[network.name] = true;
            list.push(network);
        }
        list.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            if (a.known !== b.known) return a.known ? -1 : 1;
            const delta = root.signalBucket(b.signalStrength) - root.signalBucket(a.signalStrength);
            return delta || a.name.localeCompare(b.name);
        });
        orderedNetworks = list;
    }

    Connections {
        target: root.wifiDevice ? root.wifiDevice.networks : null
        function onValuesChanged(): void { root.recomputeNetworks(); }
    }

    Timer {
        interval: 5000
        repeat: true
        running: root.wifiDetailOpen
        onTriggered: root.recomputeNetworks()
    }
    onWifiDetailOpenChanged: if (wifiDetailOpen) recomputeNetworks()

    function toggleWifi(): void {
        if (Exec.dryRun) {
            console.log("Dashboard: DRY RUN, not toggling Wi-Fi");
            return;
        }
        if (Networking.wifiHardwareEnabled)
            Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    function toggleBluetooth(): void {
        if (Exec.dryRun) {
            console.log("Dashboard: DRY RUN, not toggling Bluetooth");
            return;
        }
        const adapter = Bluetooth.defaultAdapter;
        if (adapter)
            adapter.enabled = !adapter.enabled;
    }

    function powerProfileName(): string {
        switch (PowerProfiles.profile) {
        case PowerProfile.PowerSaver: return "Power save";
        case PowerProfile.Performance: return "Performance";
        default: return "Balanced";
        }
    }

    function powerProfileIcon(): string {
        switch (PowerProfiles.profile) {
        case PowerProfile.PowerSaver: return "leaf";
        case PowerProfile.Performance: return "speedometer";
        default: return "scale_balance";
        }
    }

    function togglePowerSave(): void {
        if (Exec.dryRun) {
            console.log("Dashboard: DRY RUN, not changing power profile");
            return;
        }
        PowerProfiles.profile = powerProfileOn ? PowerProfile.Balanced : PowerProfile.PowerSaver;
    }

    function togglePerformance(): void {
        if (Exec.dryRun) {
            console.log("Dashboard: DRY RUN, not changing power profile");
            return;
        }
        if (powerProfileOn) {
            PowerProfiles.profile = PowerProfile.Balanced;
        } else if (PowerProfiles.hasPerformanceProfile) {
            PowerProfiles.profile = PowerProfile.Performance;
        }
    }

    function resetWifi(): void {
        wifiWatchdog.stop();
        wifiErrorClear.stop();
        activeNetwork = null;
        wifiPhase = "idle";
        pskText = "";
        pskAttempted = false;
        wifiError = "";
    }

    function activateNetwork(network: var): void {
        if (Exec.dryRun) {
            console.log("Dashboard: DRY RUN, not connecting to Wi-Fi");
            return;
        }
        if (!network)
            return;
        if (network.connected) {
            network.disconnect();
            return;
        }
        activeNetwork = network;
        pskText = "";
        pskAttempted = false;
        wifiError = "";
        wifiPhase = "connecting";
        wifiWatchdog.restart();
        // The backend may already know the password. Ask only after NoSecrets.
        network.connect();
    }

    function submitPsk(): void {
        if (Exec.dryRun) {
            console.log("Dashboard: DRY RUN, not submitting Wi-Fi credentials");
            return;
        }
        if (!activeNetwork)
            return;
        const valid = pskText.length === 64 ? /^[0-9a-fA-F]{64}$/.test(pskText)
                                           : pskText.length >= 8 && pskText.length <= 63;
        if (!valid) {
            wifiError = "Password must be 8–63 characters";
            return;
        }
        pskAttempted = true;
        wifiError = "";
        wifiPhase = "connecting";
        wifiWatchdog.restart();
        activeNetwork.connectWithPsk(pskText);
    }

    function wifiFailure(reason: var): void {
        wifiWatchdog.stop();
        if (reason === ConnectionFailReason.NoSecrets && canUsePsk(activeNetwork.security)) {
            wifiPhase = "needsPsk";
            wifiError = pskAttempted ? "Wrong password" : "";
        } else {
            wifiPhase = "error";
            wifiError = reason === ConnectionFailReason.NoSecrets
                    ? "Enterprise networks aren't supported here" : "Connection failed";
            wifiErrorClear.restart();
        }
    }

    Connections {
        target: root.activeNetwork
        function onConnectionFailed(reason: var): void { root.wifiFailure(reason); }
        function onConnectedChanged(): void {
            if (root.activeNetwork && root.activeNetwork.connected) {
                root.resetWifi();
                root.recomputeNetworks();
            }
        }
    }

    Timer {
        id: wifiWatchdog
        interval: 25000
        repeat: false
        onTriggered: {
            root.wifiPhase = "error";
            root.wifiError = "Connection timed out";
            wifiErrorClear.restart();
        }
    }
    Timer {
        id: wifiErrorClear
        interval: 4000
        repeat: false
        onTriggered: root.resetWifi()
    }
    onActiveNetworkChanged: if (!activeNetwork && wifiPhase !== "idle") resetWifi()

    // Tailscale has no native Quickshell module. Poll slowly for the overview
    // button and faster while its detail view is open.
    function refreshVpn(): void {
        if (!vpnStatus.running)
            vpnStatus.running = true;
    }
    function toggleVpn(): void {
        if (Exec.dryRun) {
            console.log("Dashboard: DRY RUN, not changing Tailscale state");
            return;
        }
        if (vpnBusy) return;
        vpnBusy = true;
        vpnError = "";
        vpnAction.command = ["tailscale", vpnRunning ? "down" : "up"];
        vpnAction.running = true;
    }
    function stripSuffix(name: string, suffix: string): string {
        let result = name.replace(/\.$/, "");
        if (suffix && result.indexOf("." + suffix) > 0)
            result = result.substring(0, result.length - suffix.length - 1);
        return result;
    }
    function applyVpnStatus(json: var): void {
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
        const encoded = JSON.stringify(list);
        if (encoded !== lastPeersJson) {
            lastPeersJson = encoded;
            peers = list;
        }
    }

    Process {
        id: vpnStatus
        command: ["tailscale", "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.applyVpnStatus(JSON.parse(text)); }
                catch (error) { root.backendState = ""; root.peers = []; }
            }
        }
    }
    Process {
        id: vpnAction
        stderr: StdioCollector {
            onStreamFinished: if (text.trim() !== "") root.vpnError = text.trim()
        }
        onExited: {
            root.vpnBusy = false;
            root.refreshVpn();
        }
    }
    Timer {
        interval: root.vpnDetailOpen ? 3000 : 30000
        running: true
        repeat: true
        onTriggered: root.refreshVpn()
    }
    function toggleDnd(): void { Notifs.toggleDnd(); }
    function toggleCaffeine(): void {
        if (Exec.dryRun) {
            console.log("Dashboard: DRY RUN, not changing idle inhibition");
            return;
        }
        Idle.toggleInhibit();
    }
}
