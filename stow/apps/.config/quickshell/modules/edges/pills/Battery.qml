import QtQuick
import qs.theme
import qs.components
import qs.services

// Battery level. Unavailable on machines without a battery.
// Options: showPercent (bool, default true).
PillWidget {
    id: root

    property bool showPercent: true

    available: Battery.available
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    // Fresher readings only while the pill is actually on screen.
    Ref {
        service: Battery
        active: root.visible
    }

    Grid {
        id: row

        columns: root.vertical ? 1 : 2
        spacing: Theme.spacing.xs
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        Icon {
            name: Battery.icon
            color: !Battery.pluggedIn && Battery.percent <= 15 ? Theme.color.danger : Theme.color.text
        }

        StyledText {
            visible: root.showPercent
            text: Battery.percent + "%"
            font.pixelSize: root.vertical ? Theme.font.xs : Theme.font.md
        }
    }
}
