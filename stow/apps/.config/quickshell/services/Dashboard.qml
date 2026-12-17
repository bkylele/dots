pragma Singleton

import QtQuick
import Quickshell

// Which detail view (Wi-Fi, Bluetooth, VPN) the dashboard overview shows.
// The system state behind each view lives in its own service.
Singleton {
    id: root

    property string detail: ""

    function setDetail(id: string): void {
        detail = id;
    }

    function closeDetail(): void {
        setDetail("");
    }
}
