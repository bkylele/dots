import QtQuick
import qs.components
import qs.config
import qs.services
import qs.theme

// A bell showing do-not-disturb and whether there is unread history. A badge
// with the count pops when it changes.
PillWidget {
    available: Config.notifications.enabled
    implicitWidth: bell.implicitWidth
    implicitHeight: bell.implicitHeight

    Icon {
        id: bell

        name: Notifs.dnd ? "bell_off_outline" : Notifs.history.length ? "bell_badge_outline" : "bell_outline"
        color: Notifs.dnd ? Theme.color.textMuted : Theme.color.text
    }

    StyledRect {
        id: badge

        readonly property int count: Notifs.history.length

        anchors.horizontalCenter: bell.right
        anchors.verticalCenter: bell.top
        width: Math.max(height, badgeText.implicitWidth + Theme.spacing.xs * 2)
        height: badgeText.implicitHeight + 2
        radius: height / 2
        color: Theme.color.primary
        visible: scale > 0.01
        scale: count > 0 && !Notifs.dnd ? 1 : 0
        transformOrigin: Item.Center

        Behavior on scale {
            Anim {
                duration: Theme.anim.normal
                curve: Theme.anim.curves.expressiveFast
            }
        }

        onCountChanged: if (count > 0) pop.restart()

        SequentialAnimation {
            id: pop

            Anim {
                target: badge
                property: "scale"
                to: 1.3
                duration: Theme.anim.fast / 2
                curve: Theme.anim.curves.standardDecel
            }
            Anim {
                target: badge
                property: "scale"
                to: 1
                duration: Theme.anim.normal
                curve: Theme.anim.curves.expressiveFast
            }
        }

        StyledText {
            id: badgeText

            anchors.centerIn: parent
            text: badge.count > 99 ? "99+" : badge.count
            color: Theme.color.primaryText
            font.pixelSize: Theme.font.xs
            font.weight: Font.DemiBold
        }
    }
}
