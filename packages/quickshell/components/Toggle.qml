import QtQuick
import qs.theme

// On/off switch. Emits toggled(); the owner flips `checked` (so it can stay
// bound to the real state).
ButtonBase {
    id: root

    property bool checked: false

    signal toggled

    implicitWidth: 46
    implicitHeight: 26
    radius: height / 2
    color: disabled ? Theme.color.disabled : checked ? Theme.color.primary : Theme.color.inactive
    tint: checked ? Theme.color.primaryText : Theme.color.text
    Accessible.role: Accessible.CheckBox
    Accessible.checkable: true
    Accessible.checked: checked
    onClicked: toggled()

    StyledRect {
        // The knob grows when on and stretches while pressed.
        readonly property real size: root.height - (root.checked ? 6 : 8)

        width: size + (root.pressed ? 4 : 0)
        height: size
        radius: height / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? parent.width - width - 3 : 4
        color: root.checked ? Theme.color.primaryText : Theme.color.surface

        Behavior on x {
            Anim {
                duration: Theme.anim.normal
                curve: Theme.anim.curves.expressive
            }
        }
        Behavior on width {
            Anim {
                duration: Theme.anim.fast
            }
        }
        Behavior on height {
            Anim {
                duration: Theme.anim.fast
            }
        }
    }
}
