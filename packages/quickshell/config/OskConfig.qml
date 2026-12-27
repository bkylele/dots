import QtQuick

// On-screen keyboard. It never opens by itself: swipe up from the bottom edge
// of a touchscreen, or call `qs ipc call osk toggle`. Keys are typed with
// wtype (the virtual-keyboard Wayland protocol), into whatever window has
// keyboard focus.
QtObject {
    property bool enabled: true

    // Open the keyboard with a touch swipe up from the bottom screen edge.
    property bool swipeToOpen: true
    // Height of the touch-only strip along the bottom edge that starts the
    // swipe, in pixels. It takes all pointer input in that strip (mouse too),
    // so keep it thin.
    property int swipeThickness: 10
    // How far the finger must travel up before the keyboard opens, in pixels.
    property int swipeDistance: 60
    // The middle of the bottom edge, where the bottom pill and its strip sit
    // (swiping up there opens their panel), never opens the keyboard. This
    // widens that gap on each side, in pixels.
    property int swipeGapMargin: 40

    // Keyboard height as a fraction of the screen height, and its cap in pixels.
    property real heightFraction: 0.36
    property int maxHeight: 420
    // Widest the key area gets, in pixels; it is centred on wider screens.
    property int maxWidth: 1400

    // Shrink windows so the keyboard does not cover them (like GNOME).
    // false: the keyboard floats over windows.
    property bool reserveSpace: true

    // Add a row of Esc, Tab, Home, End and arrow keys (for terminals).
    property bool extraKeys: false

    // Long-press a key for accented variants (ms before the popup appears).
    property int longPressDelay: 450
    // Held Backspace / arrow keys repeat: delay before the first repeat, then
    // the interval between repeats (ms).
    property int repeatDelay: 400
    property int repeatInterval: 60

    // Drag along the space bar to move the cursor (a tap still types a space):
    // one arrow key per step of finger travel, in pixels. The first step is
    // also how far the finger must move before a press stops being a tap.
    property int cursorStepX: 16
    property int cursorStepY: 36
}
