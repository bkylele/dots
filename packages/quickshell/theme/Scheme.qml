import QtQuick

// A colour scheme: the only place colours are defined. To make one, copy
// schemes/Light.qml to schemes/MyScheme.qml and set appearance.scheme to
// "my-scheme". Components use these roles, never literal colours.
//
// Surfaces form a tonal ladder: background (the panel) < card (a well inside
// it) < cardHigh (a well inside a card, or a pressed card). Edges between
// layers get a hairline `border`; elevated things also cast a `shadow`.
QtObject {
    property bool dark: false

    // Surfaces, from back to front.
    property color background: "#F3F4F8"   // open panels (launcher, session, ...)
    property color surface: "#FFFFFF"      // pills, popups, cards that float (notifications, OSD)
    property color card: "#E9EBF1"         // cards and wells inside a panel
    property color cardHigh: "#D6DAE4"     // emphasised or pressed card, chips inside a card
    property color outline: "#CED2DD"      // separators and the tracks of sliders/meters

    // Hairline borders. Translucent (#AARRGGBB) so they read on any surface.
    property color border: "#1A1D2433"       // panel and card edges
    property color borderStrong: "#331D2433" // hovered/raised edges, inputs

    // Text and icons.
    property color text: "#1C2030"
    property color textMuted: "#565D72"
    property color textDim: "#8A90A3"

    // Toggle fills.
    property color primary: "#4C5BD4"      // "on"
    property color primaryText: "#FFFFFF"
    // A soft tint of primary: selected rows, active chips, today's date.
    property color primaryContainer: "#E0E4FC"
    property color primaryContainerText: "#252F7A"
    property color inactive: "#C4C8D4"     // "off"
    property color disabled: "#E1E3EA"     // unavailable

    // Accents and status.
    property color accent: "#4C5BD4"       // progress, links, focus rings
    property color accentText: "#FFFFFF"
    property color success: "#2E9460"
    property color warning: "#C27612"
    property color danger: "#D63B50"
    property color dangerText: "#FFFFFF"

    // Dims the screen behind an open panel (opacity: appearance.scrimOpacity).
    property color scrim: "#0B0E17"
    // Drop shadows under panels, pills and popups.
    property color shadow: "#1A1F33"
}
