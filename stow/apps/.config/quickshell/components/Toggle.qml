import QtQuick
import qs.theme

// On/off switch. Emits toggled(); the owner flips `checked` (so it can stay
// bound to the real state).
Item {
    id: root

    property bool checked: false
    property bool disabled: false

    signal toggled

    implicitWidth: 44
    implicitHeight: 26

    StyledRect {
        anchors.fill: parent
        radius: height / 2
        color: root.disabled ? Theme.color.disabled : root.checked ? Theme.color.primary : Theme.color.inactive

        StyledRect {
            width: parent.height - 6
            height: width
            radius: width / 2
            y: 3
            x: root.checked ? parent.width - width - 3 : 3
            color: Theme.color.surface

            Behavior on x {
                Anim {
                    duration: Theme.anim.fast
                }
            }
        }

        StateLayer {
            disabled: root.disabled
            onClicked: root.toggled()
        }
    }
}
