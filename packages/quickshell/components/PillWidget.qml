import QtQuick
import Quickshell

// Root type of a pill widget (modules/edges/pills/*.qml). Size it with
// implicitWidth/implicitHeight; the pill lays widgets out in a row on the top
// and bottom edges and in a column on the left and right ones. Options from
// the config entry ({ id: "clock", format: "hh:mm" }) arrive as properties of
// the same name, so declare each option as a property with its default.
Item {
    property ShellScreen screen: null
    property string edge: "top"
    readonly property bool vertical: edge === "left" || edge === "right"

    // False when the widget has nothing to show (no battery, module disabled):
    // the pill leaves it out, a cycling pill skips it, and an edge whose
    // widgets are all unavailable has no pill.
    property bool available: true

    // Pops the pill out for `duration` ms (0: edges.touchTimeout) without
    // hover, e.g. when the widget's state changes (workspace switch). A
    // cycling pill switches to this widget.
    signal revealRequested(int duration)

    visible: available
}
