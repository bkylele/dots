import QtQuick

// A colour scheme: the only place colours are defined. To make one, copy
// schemes/Light.qml to schemes/MyScheme.qml and set appearance.scheme to
// "my-scheme". Components use these roles, never literal colours.
QtObject {
    property bool dark: false

    // Surfaces, from back to front.
    property color background: "#F8F8F8"   // open panels (dashboard, launcher, ...)
    property color surface: "#FFFFFF"      // pills, popups, raised elements
    property color card: "#F0F0F0"         // cards and wells inside a panel
    property color cardHigh: "#E4E4E4"     // emphasised or pressed card
    property color outline: "#E8E8E8"      // separators and borders

    // Text and icons.
    property color text: "#333333"
    property color textMuted: "#666666"
    property color textDim: "#999999"

    // Toggle fills.
    property color primary: "#444444"      // "on"
    property color primaryText: "#FFFFFF"
    property color inactive: "#BBBBBB"     // "off"
    property color disabled: "#D8D8D8"     // unavailable

    // Accents and status.
    property color accent: "#4A90E2"       // progress, links, focus rings
    property color accentText: "#FFFFFF"
    property color warning: "#F5A623"
    property color danger: "#E5484D"
    property color dangerText: "#FFFFFF"

    // Dims the screen behind an open panel (opacity: appearance.scrimOpacity).
    property color scrim: "#000000"
}
