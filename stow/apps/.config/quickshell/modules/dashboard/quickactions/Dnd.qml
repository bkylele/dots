import QtQuick
import qs.services
import qs.modules.dashboard

DashboardAction {
    icon: Notifs.dnd ? "bell_off" : "bell"
    label: "Quiet"
    active: Notifs.dnd
    onTriggered: Dashboard.toggleDnd()
}
