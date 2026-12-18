import QtQuick

// One screen edge. Hovering (or tapping) a strip on the edge reveals a pill
// made of the widgets in `pill`. The edge
// also hosts every panel in `panels` when it is opened some other way (IPC,
// keybind), unfolding it from this edge.
QtObject {
    // Pill widgets, in order. Each entry is an id ("clock") or an object with an
    // id plus options for that widget ({ id: "clock", format: "hh:mm" }).
    // id "foo-bar" loads modules/edges/pills/FooBar.qml. Empty: no pill.
    property list<var> pill: []

    // Show one pill widget at a time. Left-click cycles the widgets and
    // right-click or touch-and-hold opens the default panel.
    property bool cyclePill: false

    // Panel ids hosted by this edge. id "foo" loads modules/foo/FooPanel.qml.
    property list<string> panels: []

    // Where along the edge the trigger strip and pill sit.
    property string align: "center"   // "start" | "center" | "end"

    // Size of the invisible hover/tap strip along the edge, in pixels.
    property int triggerLength: 300
    property int triggerThickness: 8

    // Gap between the revealed pill and the screen edge.
    property int margin: 10
}
