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

    readonly property real clamped: Math.max(0, Math.min(1, value))
    readonly property bool active: drag.pressed || drag.containsMouse

    signal moved(real value)

    implicitWidth: 200
    implicitHeight: Theme.size.button

    StyledRect {
        id: track

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.thickness + (root.active ? 2 : 0)
        radius: height / 2
        color: Theme.color.outline

        Behavior on height {
            Anim {
                duration: Theme.anim.fast
            }
        }

        StyledRect {
            id: bar

            width: Math.max(parent.height, parent.width * root.clamped)
            height: parent.height
            radius: parent.radius
            color: root.disabled ? Theme.color.disabled : root.fill

            Behavior on width {
                enabled: !drag.pressed
                Anim {
                    duration: Theme.anim.normal
                }
            }
        }

        // Handle at the end of the fill; grows under the pointer.
        StyledRect {
            property real size: root.disabled ? 0 : root.thickness + (drag.pressed ? 12 : root.active ? 10 : 6)

            width: size
            height: size
            radius: size / 2
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(parent.width - width, bar.width - width / 2 - parent.height / 2))
            color: root.fill
            border.width: 2
            border.color: Theme.color.surface

            Behavior on size {
                Anim {
                    duration: Theme.anim.normal
                    curve: Theme.anim.curves.expressiveFast
                }
            }
        }
    }

    MouseArea {
        id: drag

        anchors.fill: parent
        enabled: !root.disabled
        hoverEnabled: true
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
