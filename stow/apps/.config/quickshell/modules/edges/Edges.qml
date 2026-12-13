import QtQuick
import Quickshell
import qs.config

// The edge overlays, one per screen (Config.edges.screens; empty = all).
Variants {
    model: Quickshell.screens.filter(s => Config.edges.screens.length === 0 || Config.edges.screens.includes(s.name))

    Overlay {}
}
