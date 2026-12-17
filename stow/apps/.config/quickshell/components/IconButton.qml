import QtQuick
import qs.theme

// Round icon button. `active` fills it (for toggles).
ButtonBase {
    id: root

    property string icon: ""
    property int iconSize: Theme.size.icon
    property bool fadeIconOnChange: false
    property string displayedIcon: ""
    property bool active: false
    // Fill when not active; transparent by default.
    property color idleColor: "transparent"
    property color disabledColor: "transparent"
    // Centre the glyph's ink rather than its advance box (for glyphs that sit
    // off-centre in their cell).
    property bool centerGlyph: false

    implicitWidth: Theme.size.button
    implicitHeight: Theme.size.button
    radius: height / 2
    color: disabled ? disabledColor : active ? Theme.color.primary : idleColor
    tint: active ? Theme.color.primaryText : Theme.color.text

    Component.onCompleted: displayedIcon = icon
    onIconChanged: {
        if (!fadeIconOnChange || !Theme.anim.enabled || displayedIcon === "")
            displayedIcon = icon;
        else
            iconFade.restart();
    }

    Icon {
        id: glyph

        anchors.centerIn: parent
        anchors.horizontalCenterOffset: root.centerGlyph ? ink.advanceWidth / 2 - ink.tightBoundingRect.x - ink.tightBoundingRect.width / 2 : 0
        anchors.verticalCenterOffset: root.centerGlyph ? height / 2 - baselineOffset - ink.tightBoundingRect.y - ink.tightBoundingRect.height / 2 : 0
        name: root.displayedIcon
        size: root.iconSize
        color: root.disabled ? Theme.color.textDim : root.active ? Theme.color.primaryText : Theme.color.textMuted
    }

    TextMetrics {
        id: ink

        font: glyph.font
        text: glyph.text
    }

    SequentialAnimation {
        id: iconFade

        Anim {
            target: glyph
            property: "opacity"
            to: 0
            duration: Theme.anim.fast / 2
            easing.type: Theme.anim.accelerate
        }
        ScriptAction {
            script: root.displayedIcon = root.icon
        }
        Anim {
            target: glyph
            property: "opacity"
            to: 1
            duration: Theme.anim.fast / 2
        }
    }
}
