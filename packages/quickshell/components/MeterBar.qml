import QtQuick
import qs.theme

// A read-only level bar: an outline-toned track with a rounded fill that
// glides to `value` (0..1). For levels the user can drag, use Slider.
//
//   MeterBar { Layout.fillWidth: true; value: SystemStats.cpuPercent / 100 }
StyledRect {
    id: root

    property real value: 0
    property color fill: Theme.color.primary
    property int thickness: 6

    implicitWidth: 120
    implicitHeight: thickness
    radius: height / 2
    color: Theme.color.outline

    StyledRect {
        readonly property real fraction: Math.max(0, Math.min(1, root.value))

        width: fraction > 0 ? Math.max(parent.height, parent.width * fraction) : 0
        height: parent.height
        radius: parent.radius
        color: root.fill

        Behavior on width {
            Anim {
                duration: Theme.anim.slow
            }
        }
    }
}
