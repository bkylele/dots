import QtQuick

// A ListView with the shell's defaults: clipped to its bounds, no overscroll
// bounce, and a hairline gap between rows.
ListView {
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    spacing: 2
}
