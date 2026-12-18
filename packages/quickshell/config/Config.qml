pragma Singleton

import QtQuick

// Your shell configuration. Only write what you want to change: everything
// else keeps the default declared in the section's file in this folder
// (Defaults.qml lists the sections). Saving this file reloads the shell.
//
// Syntax: a dotted override changes one option,
//     launcher.maxResults: 10
// a block changes several in one section,
//     osd { timeout: 2000; volumeStep: 2 }
// and a list replaces the default list entirely:
//     edges.top.pill: ["clock", { id: "battery", showPercent: false }]
Defaults {
    appearance.scheme: "light"
}
