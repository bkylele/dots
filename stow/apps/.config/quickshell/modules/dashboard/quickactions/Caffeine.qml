import QtQuick
import qs.services
import qs.modules.dashboard

DashboardAction {
    icon: "coffee"
    label: "Caffeine"
    active: Idle.inhibited
    onTriggered: Dashboard.toggleCaffeine()
}
