pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

Singleton {
    id: root

    readonly property bool inhibited: saved.inhibited

    function setInhibited(enabled: bool): void {
        saved.inhibited = enabled;
    }

    function toggleInhibit(): void {
        setInhibited(!inhibited);
    }

    StateFile {
        name: "idle"
        adapter: JsonAdapter {
            id: saved
            property bool inhibited: false
        }
    }

    IpcHandler {
        enabled: Config.idle.enabled
        target: "idle"
        function inhibited(): bool { return root.inhibited; }
        function setInhibited(enabled: bool): void { root.setInhibited(enabled); }
        function toggleInhibit(): bool {
            root.toggleInhibit();
            return root.inhibited;
        }
    }
}
