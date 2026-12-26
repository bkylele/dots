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
    // Fill and ink when active (a destructive button can use danger/dangerText).
    property color activeColor: Theme.color.primary
    property color activeTextColor: Theme.color.primaryText
    // Centre the glyph's ink rather than its advance box (for glyphs that sit
    // off-centre in their cell).
    property bool centerGlyph: false

    implicitWidth: Theme.size.button
    implicitHeight: Theme.size.button
    radius: height / 2
    color: disabled ? disabledColor : active ? activeColor : idleColor
    tint: active ? activeTextColor : Theme.color.text
    // A quick squeeze under the finger that springs back on release.
    scale: pressed ? 0.92 : 1

    Behavior on scale {
        Anim {
            duration: root.pressed ? Theme.anim.fast : Theme.anim.normal
            curve: root.pressed ? Theme.anim.curves.standard : Theme.anim.curves.expressiveFast
        }
    }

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
        color: root.disabled ? Theme.alpha(Theme.color.text, Theme.disabledOpacity) : root.active ? root.activeTextColor : root.hovered ? Theme.color.text : Theme.color.textMuted
    }

    TextMetrics {
        id: ink

        font: glyph.font
        text: glyph.text
    }

    SequentialAnimation {
        id: iconFade

        ParallelAnimation {
            Anim {
                target: glyph
                property: "opacity"
                to: 0
                duration: Theme.anim.fast / 2
                curve: Theme.anim.curves.standardAccel
            }
            Anim {
                target: glyph
                property: "scale"
                to: 0.6
                duration: Theme.anim.fast / 2
                curve: Theme.anim.curves.standardAccel
            }
        }
        ScriptAction {
            script: root.displayedIcon = root.icon
        }
        ParallelAnimation {
            Anim {
                target: glyph
                property: "opacity"
                to: 1
                duration: Theme.anim.fast
                curve: Theme.anim.curves.standardDecel
            }
            Anim {
                target: glyph
                property: "scale"
                to: 1
                duration: Theme.anim.normal
                curve: Theme.anim.curves.expressiveFast
            }
        }
    }
}
