import QtQuick
import qs.theme

// Makes its parent a button: fills the parent, draws the hover/press overlay
// with the parent's corner radius, and emits clicked(). Put it inside any
// rectangle:
//
//   StyledRect {
//       radius: Theme.radius.md
//       StateLayer { onClicked: doThing() }
//   }
MouseArea {
    id: root

    // Overlay tint; use the colour of the content drawn on the parent.
    property color tint: Theme.color.text
    property bool disabled: false
    property real radius: parent?.radius ?? 0

    anchors.fill: parent
    enabled: !disabled
    hoverEnabled: true
    cursorShape: disabled ? Qt.ArrowCursor : Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton

    StyledRect {
        anchors.fill: parent
        radius: root.radius
        color: Theme.alpha(root.tint, root.pressed ? Theme.pressOpacity : root.containsMouse ? Theme.hoverOpacity : 0)
    }
}
