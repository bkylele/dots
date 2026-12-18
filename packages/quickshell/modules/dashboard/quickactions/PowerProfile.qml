import QtQuick
import qs.services
import qs.modules.dashboard

DashboardAction {
    hasDetails: true
    fadeIconOnChange: true
    icon: Power.icon
    label: `Power profile: ${Power.name}`
    active: Power.active
    secondaryActionDescription: Power.active
        ? qsTr("Click to return to balanced")
        : Power.performanceAvailable
            ? qsTr("Left click for power save; right click for performance")
            : qsTr("Click for power save; performance is unavailable")
    onTriggered: Power.togglePowerSave()
    onInspected: Power.togglePerformance()
}
