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

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.tint
        opacity: root.pressed ? Theme.pressOpacity : root.containsMouse ? Theme.hoverOpacity : 0

        // Presses land at once; hover fades in and out gently.
        Behavior on opacity {
            Anim {
                duration: root.pressed ? Theme.anim.fast / 2 : Theme.anim.fast
                curve: Theme.anim.curves.effects
            }
        }
    }
}
