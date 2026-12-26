pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

// Dashboard navigation: which tab is shown and which detail page (Wi-Fi,
// Bluetooth, VPN, mixer, ...) is open over it. The system state behind each
// view lives in its own service.
Singleton {
    id: root

    property string detail: ""
    // The tab id (Config.dashboard.tabs) the dashboard shows or should show.
    property string tab: ""

    // Asks an open dashboard to slide to `tab`; a dashboard that opens later
    // starts on it.
    signal tabRequested

    function setDetail(id: string): void {
        detail = id;
    }

    function closeDetail(): void {
        setDetail("");
    }

    function showTab(id: string): void {
        tab = id;
        tabRequested();
    }

    function tabIds(): var {
        return Config.dashboard.tabs.map(entry => Registry.entryId(entry));
    }

    IpcHandler {
        target: "dashboard"

        // Opens the dashboard on a tab: `qs ipc call dashboard tab player`.
        function tab(id: string): string {
            if (!root.tabIds().includes(id))
                return `no tab "${id}"; tabs: ${root.tabIds().join(", ")}`;
            root.closeDetail();
            root.showTab(id);
            Panels.open("dashboard", "");
            return id;
        }

        // Opens a detail page over the current tab: `dashboard detail mixer`.
        function detail(id: string): string {
            Panels.open("dashboard", "");
            root.setDetail(id);
            return id;
        }

        function tabs(): string {
            return root.tabIds().join("\n");
        }
    }
}
