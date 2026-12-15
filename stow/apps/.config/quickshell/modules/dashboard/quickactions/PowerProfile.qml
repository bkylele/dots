import QtQuick
import Quickshell.Services.UPower
import qs.components
import qs.services
import qs.theme

Item {
    id: root

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight
    property string displayedIcon: Dashboard.powerProfileIcon()

    IconButton {
        id: button

        anchors.fill: parent
        icon: ""
        active: Dashboard.powerProfileOn
        hasSecondaryAction: true
        Accessible.name: `Power profile: ${Dashboard.powerProfileName()}`
        Accessible.description: Dashboard.powerProfileOn
            ? qsTr("Click to return to balanced")
            : PowerProfiles.hasPerformanceProfile
                ? qsTr("Left click for power save; right click for performance")
                : qsTr("Click for power save; performance is unavailable")
        onClicked: Dashboard.togglePowerSave()
        onRightClicked: Dashboard.togglePerformance()
    }

    Icon {
        id: glyph

        anchors.centerIn: button
        name: root.displayedIcon
        color: Dashboard.powerProfileOn ? Theme.color.primaryText : Theme.color.textMuted
    }

    Connections {
        target: PowerProfiles
        function onProfileChanged(): void {
            if (Theme.anim.enabled)
                iconFade.restart();
            else
                root.displayedIcon = Dashboard.powerProfileIcon();
        }
    }

    SequentialAnimation {
        id: iconFade

        NumberAnimation {
            target: glyph
            property: "opacity"
            to: 0
            duration: Theme.anim.fast / 2
            easing.type: Theme.anim.accelerate
        }
        ScriptAction { script: root.displayedIcon = Dashboard.powerProfileIcon() }
        NumberAnimation {
            target: glyph
            property: "opacity"
            to: 1
            duration: Theme.anim.fast / 2
            easing.type: Theme.anim.standard
        }
    }
}
