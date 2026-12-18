import QtQuick
import qs.theme

// NumberAnimation with the theme's timing. Override duration/easing.type with
// other tokens: Anim { duration: Theme.anim.fast; easing.type: Theme.anim.emphasized }
NumberAnimation {
    duration: Theme.anim.normal
    easing.type: Theme.anim.standard
}
