import QtQuick
import qs.theme
import qs.components
import qs.services

// The floating popup that shows the open dashboard detail page
// (details/<Dashboard.detail>.qml) over a tab. DashboardTab includes one; use
// it directly only in a tab that doesn't derive from DashboardTab.
Item {
    id: root

    property real diameter: 0
    readonly property bool modal: Dashboard.detail !== ""
    // Kept through the exit animation so the page doesn't vanish mid-fade.
    property string displayedDetail: Dashboard.detail

    Connections {
        target: Dashboard

        function onDetailChanged(): void {
            if (Dashboard.detail !== "")
                root.displayedDetail = Dashboard.detail;
        }
    }

    // Clicking outside the popup closes it.
    MouseArea {
        anchors.fill: parent
        enabled: root.modal
        onClicked: Dashboard.closeDetail()
    }

    Elevation {
        target: popup
        level: Theme.elevation.popup
    }

    StyledRect {
        id: popup

        anchors.centerIn: parent
        width: Math.min(parent.width, root.diameter * 0.68)
        height: parent.height
        radius: Theme.radius.xl
        color: Theme.color.surface
        border.width: Theme.border.width
        border.color: Theme.border.color
        opacity: root.modal ? 1 : 0
        scale: root.modal ? 1 : 0.92
        visible: opacity > 0
        enabled: root.modal

        Behavior on opacity {
            Anim {
                duration: root.modal ? Theme.anim.slow : Theme.anim.fast
                curve: root.modal ? Theme.anim.curves.emphasizedDecel : Theme.anim.curves.standardAccel
            }
        }
        Behavior on scale {
            Anim {
                duration: root.modal ? Theme.anim.slow : Theme.anim.fast
                curve: root.modal ? Theme.anim.curves.emphasizedDecel : Theme.anim.curves.standardAccel
            }
        }
        onOpacityChanged: {
            if (opacity === 0 && !root.modal)
                root.displayedDetail = "";
        }

        // Swallow clicks on the popup's background so they don't close it.
        MouseArea {
            anchors.fill: parent
        }

        Loader {
            anchors.fill: parent
            anchors.margins: Theme.spacing.md
            source: root.displayedDetail ? Registry.url("modules/dashboard/details", root.displayedDetail) : ""
        }
    }
}
