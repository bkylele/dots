import QtQuick
import qs.theme
import qs.components

// A power icon (typically on the edge that hosts the session panel).
PillWidget {
    implicitWidth: icon.implicitWidth
    implicitHeight: icon.implicitHeight

    Icon {
        id: icon

        name: "power"
        color: Theme.color.textMuted
    }
}
