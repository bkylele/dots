import QtQuick
import qs.theme
import qs.components

// A MeterBar for a usage level: primary normally, warning from `warnAt`,
// danger from `dangerAt` (fractions); the colour eases between them.
MeterBar {
    property real warnAt: 0.75
    property real dangerAt: 0.9

    fill: value >= dangerAt ? Theme.color.danger : value >= warnAt ? Theme.color.warning : Theme.color.primary

    Behavior on fill {
        ColorAnim {}
    }
}
