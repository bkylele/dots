import QtQuick
import qs.components
import qs.config
import qs.services
import qs.theme

PillWidget {
    visible: Config.notifications.enabled
    implicitWidth: visible ? bell.implicitWidth : 0
    implicitHeight: visible ? bell.implicitHeight : 0

    Icon {
        id: bell

        name: Notifs.dnd ? "bell_off_outline" : Notifs.history.length ? "bell_badge_outline" : "bell_outline"
        color: Theme.color.text
    }
}
