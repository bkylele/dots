import QtQuick
import Quickshell
import qs.theme

// Root type of a panel: something an edge unfolds into (dashboard, launcher,
// session menu...). Panel "foo" lives at modules/foo/FooPanel.qml and is listed
// in some edge's `panels` in the config. Open it with Panels.open("foo") or
// `qs ipc call panels toggle foo`; close it with Panels.close().
//
// The panel's implicitWidth/implicitHeight are its size. Content is created
// when the panel opens and destroyed after it closes.
Item {
    id: root

    // --- Set by the hosting edge ---
    property ShellScreen screen: null
    property string edge: "top"

    // --- Declared by the panel ---
    // "edge": unfold against the hosting edge; "center": open centred on screen.
    property string placement: "edge"
    // Optional vertical center position for an edge panel, from 0.0 to 1.0.
    // A negative value keeps the panel hugging its edge or using placement.
    property real verticalPosition: -1
    property real radius: Theme.radius.xl
    property color background: Theme.color.background
    // Darken the screen behind the panel.
    property bool dim: true

    // Called after the open animation (focus a text field here) and when the
    // close animation starts.
    function opened(): void {}
    function closing(): void {}

    // Collect keys typed while the panel is animating open and pass them to
    // receiveOpeningInput() once it has opened (the launcher's search), so a
    // fast typist loses nothing.
    property bool acceptsOpeningInput: false
    function receiveOpeningInput(text: string, accepted: bool): void {}

    // Escape was pressed. Return true if the panel handled it (e.g. closed a
    // sub-view); otherwise the panel closes.
    function handleEscape(): bool {
        return false;
    }
}
