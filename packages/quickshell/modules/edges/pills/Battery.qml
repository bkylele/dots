import QtQuick
import qs.theme
import qs.components
import qs.services

// Battery level. Unavailable on machines without a battery.
// Options: showPercent (bool, default true).
PillWidget {
    id: root

    property bool showPercent: true
    // Charging: success; low: warning; critical: danger.
    readonly property color tone: Battery.charging ? Theme.color.success : Battery.pluggedIn ? Theme.color.text : Battery.percent <= 15 ? Theme.color.danger : Battery.percent <= 30 ? Theme.color.warning : Theme.color.text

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
            color: root.tone
        }

        StyledText {
            visible: root.showPercent
            text: Battery.percent + "%"
            color: root.tone
            font.pixelSize: root.vertical ? Theme.font.xs : Theme.font.md
        }
    }
}
