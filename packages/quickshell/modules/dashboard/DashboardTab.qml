import QtQuick
import qs.config
import qs.theme
import qs.components
import qs.services

// Root of a dashboard tab (tabs/*.qml). Children are the tab's content; it
// fills the tab's viewport inside the circle. Each tab also hosts the detail
// popup (details/<id>.qml, opened with Dashboard.setDetail(id)): while a
// detail is open the content dims, clicks outside the popup close it, and
// `modal` stops the dashboard from switching tabs.
//
//   DashboardTab {
//       ColumnLayout { anchors.fill: parent; ... }
//   }
Item {
    id: root

    // The name shown between the dashboard's tab arrows.
    property string title: ""
    // The dashboard's diameter, set by DashboardPanel.
    property real diameter: Config.dashboard.size
    readonly property bool compact: diameter < 480
    readonly property bool modal: overlay.modal
    default property alias content: body.data

    Item {
        id: body

        anchors.fill: parent
        opacity: root.modal ? 0.2 : 1
        enabled: !root.modal

        Behavior on opacity {
            Anim {
                duration: Theme.anim.normal
            }
        }
    }

    DetailOverlay {
        id: overlay

        anchors.fill: parent
        diameter: root.diameter
    }
}
