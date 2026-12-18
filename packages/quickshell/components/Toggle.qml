import QtQuick
import qs.theme

// On/off switch. Emits toggled(); the owner flips `checked` (so it can stay
// bound to the real state).
ButtonBase {
    id: root

    property bool checked: false

    signal toggled

    implicitWidth: 44
    implicitHeight: 26
    radius: height / 2
    color: disabled ? Theme.color.disabled : checked ? Theme.color.primary : Theme.color.inactive
    Accessible.role: Accessible.CheckBox
    Accessible.checkable: true
    Accessible.checked: checked
    onClicked: toggled()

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
}
