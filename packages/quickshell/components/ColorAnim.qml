import QtQuick
import qs.theme

// ColorAnimation with the theme's timing (a short fade on the effects curve).
ColorAnimation {
    property list<real> curve: Theme.anim.curves.effects

    duration: Theme.anim.normal
    easing.type: Easing.BezierSpline
    easing.bezierCurve: curve
}
