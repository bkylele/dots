import QtQuick
import qs.theme

// Round icon button. `active` fills it (for toggles).
StyledRect {
    id: root

    property string icon: ""
    property int iconSize: Theme.size.icon
    property bool active: false
    property bool disabled: false
    property bool hasSecondaryAction: false
    // Fill when not active; transparent by default.
    property color idleColor: "transparent"
    property color disabledColor: "transparent"
    property bool centerGlyph: false

    signal clicked
    signal rightClicked

    implicitWidth: Theme.size.button
    implicitHeight: Theme.size.button
    radius: height / 2
    color: disabled ? disabledColor : active ? Theme.color.primary : idleColor
    border.color: Theme.color.accent
    border.width: activeFocus ? 1 : 0
    activeFocusOnTab: !disabled
    Accessible.role: Accessible.Button
    Accessible.onPressAction: {
        if (!disabled)
            clicked();
    }
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()
    Keys.onPressed: event => {
        if (hasSecondaryAction && event.key === Qt.Key_Menu) {
            rightClicked();
            event.accepted = true;
        }
    }

    Icon {
        id: glyph

        anchors.centerIn: parent
        anchors.horizontalCenterOffset: root.centerGlyph ? ink.advanceWidth / 2 - ink.tightBoundingRect.x - ink.tightBoundingRect.width / 2 : 0
        anchors.verticalCenterOffset: root.centerGlyph ? height / 2 - baselineOffset - ink.tightBoundingRect.y - ink.tightBoundingRect.height / 2 : 0
        name: root.icon
        size: root.iconSize
        color: root.disabled ? Theme.color.textDim : root.active ? Theme.color.primaryText : Theme.color.textMuted
    }

    TextMetrics {
        id: ink

        font: glyph.font
        text: glyph.text
    }

    StateLayer {
        disabled: root.disabled
        tint: root.active ? Theme.color.primaryText : Theme.color.text
        onClicked: mouse => mouse.button === Qt.RightButton ? root.rightClicked() : root.clicked()
        onPressAndHold: mouse => {
            if (root.hasSecondaryAction)
                root.rightClicked();
            else
                mouse.accepted = false;
        }
    }
}
