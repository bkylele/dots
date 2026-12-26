import QtQuick

// Look and feel. Colours live in scheme files (theme/schemes/); everything else
// (sizes, radii, durations) is derived in theme/Theme.qml from these knobs.
QtObject {
    // Colour scheme: the name of a file in theme/schemes/, lowercase
    // ("light" -> theme/schemes/Light.qml). Add a scheme by adding a file.
    // The light/dark toggle (dashboard quick action, `qs ipc call theme
    // toggle`) overrides this until `qs ipc call theme reset`.
    property string scheme: "light"
    // The schemes the light/dark toggle switches between.
    property string lightScheme: "light"
    property string darkScheme: "dark"

    // Switch to the light scheme at sunrise and the dark one at sunset. A
    // manual toggle holds until the next sunrise or sunset.
    property bool followSun: true
    // Where you are, for the sun times. NaN: looked up from your IP address
    // (ipinfo.io) about once a week.
    property real latitude: NaN
    property real longitude: NaN

    // Tell apps too: write the mode to the desktop's color-scheme setting
    // (dconf org.gnome.desktop.interface, which the xdg portal passes on to
    // GTK 4, Qt 6, Firefox and Electron) and set the GTK 3 theme. Empty theme
    // names leave gtk-theme alone.
    property bool syncDesktop: true
    property string gtkThemeLight: "adw-gtk3"
    property string gtkThemeDark: "adw-gtk3-dark"

    property string fontFamily: "Noto Sans"
    property string monoFamily: "JetBrainsMono Nerd Font"
    // Icons are Nerd Font Material Design glyphs, referenced by name
    // (see assets/icons.json, e.g. "wifi", "power_sleep").
    property string iconFamily: "JetBrainsMono Nerd Font"

    // Multipliers applied to every font size / corner radius / gap.
    property real fontScale: 1.0
    property real roundingScale: 1.0
    property real spacingScale: 1.0

    // Hairline borders around panels, pills, cards and popups.
    property bool borders: true
    // Soft drop shadows under panels, pills and popups.
    property bool shadows: true

    property bool animations: true
    // 2.0 = everything twice as fast.
    property real animationSpeed: 1.0

    // Opacity of the screen dimming behind an open panel (0 disables it).
    property real scrimOpacity: 0.4
}
