import QtQuick
import qs.components
import qs.config
import qs.services
import qs.theme

// A bell showing do-not-disturb and whether there is unread history.
PillWidget {
    available: Config.notifications.enabled
    implicitWidth: bell.implicitWidth
    implicitHeight: bell.implicitHeight

    Icon {
        id: bell

        name: Notifs.dnd ? "bell_off_outline" : Notifs.history.length ? "bell_badge_outline" : "bell_outline"
        color: Theme.color.text
    }
}
