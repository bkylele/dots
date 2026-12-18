import QtQuick
import qs.theme

// Horizontal slider, value 0..1. Emits moved(value) while dragged; the owner
// writes the value back (so it can stay bound to the real level).
Item {
    id: root

    property real value: 0
    property bool disabled: false
    property color fill: Theme.color.primary
    property int thickness: 6

    signal moved(real value)

    implicitWidth: 200
    implicitHeight: Theme.size.button

    StyledRect {
        id: track

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.thickness
        radius: height / 2
        color: Theme.color.card

        StyledRect {
            width: Math.max(parent.height, parent.width * Math.max(0, Math.min(1, root.value)))
            height: parent.height
            radius: parent.radius
            color: root.disabled ? Theme.color.disabled : root.fill

            Behavior on width {
                enabled: !drag.pressed
                Anim {
                    duration: Theme.anim.fast
                }
            }
        }
    }

    MouseArea {
        id: drag

        anchors.fill: parent
        enabled: !root.disabled
        cursorShape: Qt.PointingHandCursor
        preventStealing: true

        function emitAt(x: real): void {
            root.moved(Math.max(0, Math.min(1, x / width)));
        }

        onPressed: mouse => emitAt(mouse.x)
        onPositionChanged: mouse => {
            if (pressed)
                emitAt(mouse.x);
        }
        onWheel: wheel => root.moved(Math.max(0, Math.min(1, root.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
