import QtQuick
import Quickshell
import Quickshell.Wayland

// A transparent layer-shell window with a namespace of "quickshell-<name>",
// which niri layer-rules can match: layer-rule { match namespace="^quickshell-osd$" ... }
// Its contents can be captured with `qs ipc call debug snapshot <name> <png>`.
PanelWindow {
    id: win

    required property string name
    default property alias content: body.data

    readonly property string debugKey: `${name}:${screen?.name ?? ""}`

    color: "transparent"
    WlrLayershell.namespace: `quickshell-${name}`

    Item {
        id: body

        anchors.fill: parent
    }

    Component.onCompleted: Debug.register(debugKey, body)
    Component.onDestruction: Debug.unregister(debugKey, body)
}
