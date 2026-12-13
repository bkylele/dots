import QtQuick
import Quickshell
import qs.config
import qs.services

Scope {
    id: root

    readonly property bool discharging: Battery.status === "Discharging"
    property var warned: []

    function check(): void {
        if (!discharging) {
            warned = [];
            return;
        }
        if (!Battery.chargeKnown)
            return;
        const crossed = Config.battery.warnLevels.filter(level => Battery.percent <= level && !warned.includes(level));
        if (!crossed.length)
            return;
        warned = warned.concat(crossed);
        const urgency = Math.min(...crossed) <= 5 ? "critical" : "normal";
        Notifs.send(qsTr("Low battery"), qsTr("%1% charge remaining").arg(Battery.percent), urgency, "");
    }

    onDischargingChanged: check()

    Connections {
        target: Battery
        function onPercentChanged(): void { root.check(); }
        function onChargeKnownChanged(): void { Qt.callLater(root.check); }
    }
}
