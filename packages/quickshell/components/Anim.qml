import QtQuick
import qs.theme

// NumberAnimation with the theme's timing: Theme.anim.normal on the standard
// curve. Override with other tokens:
//   Anim { duration: Theme.anim.slow; curve: Theme.anim.curves.emphasized }
NumberAnimation {
    property list<real> curve: Theme.anim.curves.standard

    duration: Theme.anim.normal
    easing.type: Easing.BezierSpline
    easing.bezierCurve: curve
}
