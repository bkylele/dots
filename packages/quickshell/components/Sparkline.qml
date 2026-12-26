import QtQuick
import QtQuick.Shapes
import qs.theme

// A small history graph: a rounded line with a soft fill beneath it. `values`
// are samples, oldest first, `interval` ms apart. Each time `values` changes
// the graph slides left by one sample over `interval`, so it scrolls
// continuously instead of stepping.
//
//   Sparkline { Layout.fillWidth: true; height: 32; values: SystemStats.cpuHistory; maxValue: 100 }
//
// maxValue: the value at the top; 0 scales to the largest sample (never below
// `minMax`, so an idle network doesn't fill the graph with noise).
Item {
    id: root

    property var values: []
    property real maxValue: 0
    property real minMax: 1
    property int interval: 2000
    property color color: Theme.color.primary
    property real lineWidth: 2
    // Samples the graph has room for; fewer values sit at the right edge
    // (the newest end) instead of stretching across. 0: values.length.
    property int capacity: 0

    readonly property int count: values.length
    readonly property int slots: Math.max(capacity, count)
    readonly property real step: slots > 2 ? width / (slots - 2) : width
    readonly property real ceiling: maxValue > 0 ? maxValue : Math.max(minMax, Math.max.apply(null, values))
    // The ceiling eases, so a spike doesn't rescale the whole graph at once.
    property real smoothCeiling: ceiling
    // Horizontal lag: starts at one step after a new sample, glides to 0.
    property real lag: 0

    readonly property var line: {
        const pts = [];
        const inset = lineWidth;
        const usable = Math.max(1, height - inset * 2);
        for (let i = 0; i < count; i++) {
            const level = Math.max(0, Math.min(1, values[i] / smoothCeiling));
            pts.push(Qt.point((slots - count + i) * step, inset + usable * (1 - level)));
        }
        return pts;
    }
    readonly property var area: count > 1 ? line.concat([Qt.point(line[count - 1].x, height + 2), Qt.point(line[0].x, height + 2)]) : []

    clip: true
    implicitWidth: 120
    implicitHeight: 32

    onValuesChanged: {
        slide.stop();
        lag = step;
        slide.start();
    }

    Behavior on smoothCeiling {
        Anim {
            duration: Theme.anim.slow
        }
    }

    Behavior on color {
        ColorAnim {}
    }

    NumberAnimation {
        id: slide

        target: root
        property: "lag"
        to: 0
        duration: root.interval
        easing.type: Easing.Linear
    }

    Shape {
        // Resting position puts the newest sample at the right edge; the
        // line is one step wider than the view so the slide never shows a gap.
        x: -root.step + root.lag
        width: root.width + root.step
        height: root.height
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: "transparent"
            strokeWidth: 0
            fillGradient: LinearGradient {
                y1: 0
                y2: root.height

                GradientStop {
                    position: 0
                    color: Qt.alpha(root.color, 0.32)
                }

                GradientStop {
                    position: 1
                    color: Qt.alpha(root.color, 0)
                }
            }

            PathPolyline {
                path: root.area
            }
        }

        ShapePath {
            fillColor: "transparent"
            strokeColor: root.color
            strokeWidth: root.lineWidth
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathPolyline {
                path: root.line
            }
        }
    }
}
