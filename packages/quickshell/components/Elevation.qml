import QtQuick
import QtQuick.Effects
import qs.theme

// A soft drop shadow behind a rounded surface. Put it before the surface, as a
// sibling, and point `target` at it; it follows the target's geometry and
// radius:
//
//   Elevation { target: card; level: Theme.elevation.popup }
//   StyledRect { id: card; ... }
RectangularShadow {
    id: root

    required property Item target
    property QtObject level: Theme.elevation.panel

    readonly property real strength: Theme.elevation.enabled ? Theme.elevation.strength : 0

    x: target.x
    y: target.y
    width: target.width
    height: target.height
    z: target.z - 1
    radius: target.radius ?? 0
    opacity: target.opacity
    visible: strength > 0 && target.visible && width > 0 && height > 0
    blur: level.blur
    spread: 0
    offset.y: level.offset
    color: Theme.alpha(Theme.color.shadow, level.opacity * strength)
    cached: true

    Behavior on color {
        ColorAnim {}
    }
}
