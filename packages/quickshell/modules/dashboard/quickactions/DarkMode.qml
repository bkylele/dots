import QtQuick
import qs.services
import qs.modules.dashboard

DashboardAction {
    icon: ThemeMode.dark ? "weather_night" : "white_balance_sunny"
    fadeIconOnChange: true
    label: ThemeMode.dark ? qsTr("Dark mode") : qsTr("Light mode")
    active: ThemeMode.dark
    onTriggered: ThemeMode.toggle()
}
