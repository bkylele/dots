import QtQuick

// Look and feel. Colours live in scheme files (theme/schemes/); everything else
// (sizes, radii, durations) is derived in theme/Theme.qml from these knobs.
QtObject {
    // Colour scheme: the name of a file in theme/schemes/, lowercase
    // ("light" -> theme/schemes/Light.qml). Add a scheme by adding a file.
    property string scheme: "light"

    property string fontFamily: "Noto Sans"
    property string monoFamily: "JetBrainsMono Nerd Font"
    // Icons are Nerd Font Material Design glyphs, referenced by name
    // (see assets/icons.json, e.g. "wifi", "power_sleep").
    property string iconFamily: "JetBrainsMono Nerd Font"

    // Multipliers applied to every font size / corner radius / gap.
    property real fontScale: 1.0
    property real roundingScale: 1.0
    property real spacingScale: 1.0

    property bool animations: true
    // 2.0 = everything twice as fast.
    property real animationSpeed: 1.0

    // Opacity of the screen dimming behind an open panel (0 disables it).
    property real scrimOpacity: 0.4
}
