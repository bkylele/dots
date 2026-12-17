pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking
import qs.services

// Wi-Fi: the sorted network list, scanning and the connect / password flow.
// Views hold a reference (`Ref { service: Wifi }`); scanning and list updates
// run only while there is one. This singleton is the only writer of the
// scanner, even when several screens instantiate the dashboard.
Singleton {
    id: root

    // Number of visible Wi-Fi views.
    property int refs: 0

    property var device: null
    property var networks: []
    property string phase: "idle" // idle | connecting | needsPsk | error
    property var activeNetwork: null
    property string psk: ""
    property bool pskAttempted: false
    property string error: ""

    readonly property bool active: refs > 0

    function findDevice(): void {
        const devices = Networking.devices.values;
        for (let i = 0; i < devices.length; i++) {
            if (devices[i].type === DeviceType.Wifi) {
                device = devices[i];
                return;
            }
        }
        device = null;
    }

    Component.onCompleted: findDevice()

    Connections {
        target: Networking.devices
        function onValuesChanged(): void { root.findDevice(); }
    }

    Binding {
        target: root.device
        property: "scannerEnabled"
        value: true
        when: root.device !== null && root.refs > 0 && !Exec.dryRun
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

    function toggle(): void {
        if (!Exec.allowed("toggle Wi-Fi"))
            return;
        if (Networking.wifiHardwareEnabled)
            Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    // Rebuilds the sorted list. Imperative on purpose: signal strength changes
    // constantly, and a binding would reorder rows under the pointer.
    function refresh(): void {
        if (phase !== "idle")
            return; // keep a password row stable while connecting
        if (!device) {
            networks = [];
            return;
        }

        const all = device.networks.values;
        const seen = ({});
        const list = [];
        for (let i = 0; i < all.length; i++) {
            const network = all[i];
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
        networks = list;
    }

    Connections {
        // Only while a view shows the list; becoming active refreshes anyway.
        target: root.active && root.device ? root.device.networks : null
        function onValuesChanged(): void { root.refresh(); }
    }

    Timer {
        interval: 5000
        repeat: true
        running: root.active
        onTriggered: root.refresh()
    }

    // Leaving the last view abandons a half-finished connection attempt.
    onActiveChanged: {
        if (active)
            refresh();
        else
            reset();
    }

    function reset(): void {
        watchdog.stop();
        errorClear.stop();
        activeNetwork = null;
        phase = "idle";
        psk = "";
        pskAttempted = false;
        error = "";
    }

    function activate(network: var): void {
        if (!Exec.allowed("connect to Wi-Fi"))
            return;
        if (!network)
            return;
        if (network.connected) {
            network.disconnect();
            return;
        }
        activeNetwork = network;
        psk = "";
        pskAttempted = false;
        error = "";
        phase = "connecting";
        watchdog.restart();
        // The backend may already know the password. Ask only after NoSecrets.
        network.connect();
    }

    function submitPsk(): void {
        if (!Exec.allowed("submit Wi-Fi credentials"))
            return;
        if (!activeNetwork)
            return;
        const valid = psk.length === 64 ? /^[0-9a-fA-F]{64}$/.test(psk)
                                        : psk.length >= 8 && psk.length <= 63;
        if (!valid) {
            error = "Password must be 8–63 characters";
            return;
        }
        pskAttempted = true;
        error = "";
        phase = "connecting";
        watchdog.restart();
        activeNetwork.connectWithPsk(psk);
    }

    function failed(reason: var): void {
        watchdog.stop();
        if (reason === ConnectionFailReason.NoSecrets && canUsePsk(activeNetwork.security)) {
            phase = "needsPsk";
            error = pskAttempted ? "Wrong password" : "";
        } else {
            phase = "error";
            error = reason === ConnectionFailReason.NoSecrets
                    ? "Enterprise networks aren't supported here" : "Connection failed";
            errorClear.restart();
        }
    }

    Connections {
        target: root.activeNetwork
        function onConnectionFailed(reason: var): void { root.failed(reason); }
        function onConnectedChanged(): void {
            if (root.activeNetwork && root.activeNetwork.connected) {
                root.reset();
                root.refresh();
            }
        }
    }

    Timer {
        id: watchdog

        interval: 25000
        repeat: false
        onTriggered: {
            root.phase = "error";
            root.error = "Connection timed out";
            errorClear.restart();
        }
    }

    Timer {
        id: errorClear

        interval: 4000
        repeat: false
        onTriggered: root.reset()
    }

    onActiveNetworkChanged: if (!activeNetwork && phase !== "idle") reset()
}
