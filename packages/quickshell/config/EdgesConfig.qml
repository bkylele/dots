import QtQuick

// The edge-reveal shell: there is no permanent bar. See EdgeConfig.qml.
QtObject {
    property EdgeConfig top: EdgeConfig {
        pill: ["clock", "battery"]
        cyclePill: true
        panels: ["dashboard", "launcher"]
    }
    property EdgeConfig bottom: EdgeConfig {
        pill: ["power"]
        panels: ["session", "wallpaper"]
    }
    property EdgeConfig left: EdgeConfig {
        pill: ["workspaces"]
    }
    property EdgeConfig right: EdgeConfig {
        pill: ["notifications"]
        panels: ["notifications"]
    }

    // Outputs to show the edges on, by name ("eDP-1"). Empty: every screen.
    property list<string> screens: []

    // How long a revealed pill lingers after the pointer leaves it (ms).
    property int hideDelay: 250
    // A pill revealed by a tap (no hover on touch) hides after this long (ms).
    property int touchTimeout: 4000

    // Swipe out of the top-left corner of a touchscreen to toggle niri's
    // overview, like moving the mouse into niri's hot corner. The corner is a
    // square of `cornerSize` pixels that takes pointer input (mouse too,
    // except niri's own hot-corner pixel), and the finger must travel
    // `cornerSwipeDistance` pixels.
    property bool cornerOverviewSwipe: true
    property int cornerSize: 32
    property int cornerSwipeDistance: 50
}
