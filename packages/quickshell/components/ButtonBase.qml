import QtQuick
import qs.theme

// A focusable, clickable surface: hover/press overlay, a focus ring, and
// activation by mouse, touch, Return/Enter/Space or assistive technology.
// IconButton and TextButton are built on it; build other buttons on it too
// rather than on a bare StateLayer, so they work from the keyboard.
//
//   ButtonBase {
//       implicitWidth: ...; implicitHeight: Theme.size.button
//       onClicked: doThing()
//       StyledText { anchors.centerIn: parent; text: "Go" }
//   }
StyledRect {
    id: root

    property bool disabled: false
    // Right-click, press and hold, and the Menu key emit rightClicked().
    property bool hasSecondaryAction: false
    // Overlay tint; use the colour of the content drawn on the button.
    property color tint: Theme.color.text
    readonly property bool hovered: stateLayer.containsMouse
    readonly property bool pressed: stateLayer.pressed

    signal clicked
    signal rightClicked

    function activate(): void {
        if (!disabled)
            clicked();
    }

    activeFocusOnTab: !disabled
    Accessible.role: Accessible.Button
    Accessible.onPressAction: activate()
    Keys.onReturnPressed: activate()
    Keys.onEnterPressed: activate()
    Keys.onSpacePressed: activate()
    Keys.onPressed: event => {
        if (hasSecondaryAction && !disabled && event.key === Qt.Key_Menu) {
            rightClicked();
            event.accepted = true;
        }
    }

    StateLayer {
        id: stateLayer

        z: 1
        disabled: root.disabled
        tint: root.tint
        acceptedButtons: root.hasSecondaryAction ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton
        onClicked: mouse => mouse.button === Qt.RightButton ? root.rightClicked() : root.clicked()
        onPressAndHold: mouse => {
            if (root.hasSecondaryAction)
                root.rightClicked();
            else
                mouse.accepted = false;
        }
    }

    // Keyboard focus ring, just outside the button so it never covers the
    // button's own border.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -Theme.border.focus - 1
        radius: root.radius + Theme.border.focus + 1
        color: "transparent"
        border.width: Theme.border.focus
        border.color: Theme.color.accent
        opacity: root.activeFocus ? 1 : 0
        visible: opacity > 0
        z: 2

        Behavior on opacity {
            Anim {
                duration: Theme.anim.fast
            }
        }
    }
}
