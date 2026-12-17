import QtQuick
import qs.services
import qs.modules.dashboard

DashboardAction {
    hasDetails: true
    fadeIconOnChange: true
    icon: Dashboard.powerProfileIcon()
    label: `Power profile: ${Dashboard.powerProfileName()}`
    active: Dashboard.powerProfileOn
    secondaryActionDescription: Dashboard.powerProfileOn
        ? qsTr("Click to return to balanced")
        : Dashboard.powerProfilePerformanceAvailable
            ? qsTr("Left click for power save; right click for performance")
            : qsTr("Click for power save; performance is unavailable")
    onTriggered: Dashboard.togglePowerSave()
    onInspected: Dashboard.togglePerformance()
}
